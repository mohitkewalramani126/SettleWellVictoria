// Epic 2.2 - Rental Affordability Calculator
//
// POST /api/affordability/calculate
//   Body: { weekly_income?, max_rent_share?, limit?, include_over_budget? }
//   weekly_income defaults to the current single Age Pension rate from
//   pension_rate_config (falls back to a hard-coded constant if Sheng's
//   migration hasn't run yet). Returns SA2s sorted by affordability with
//   a per-row score and stress flag.
//
// GET /api/affordability/areas?max_rent=NNN&limit=NN
//   Lighter list for the map overlay. Returns sa2_code + bucket only.

const db = require('../db');

// Fallback rate. Mirrors what Sheng loaded into pension_rate_config
// in iteration 2 ($550.15/week, single max basic). Used only when the
// config table is missing or empty.
const FALLBACK_PENSION_WEEKLY = 550.15;
const DEFAULT_RENT_SHARE = 0.30;
const DEFAULT_PAGE_SIZE = 25;
const MAX_PAGE_SIZE = 100;
const ALLOWED_SORTS = new Set(['score', 'rent_asc', 'rent_desc', 'name']);

async function getPensionWeekly() {
  try {
    const r = await db.query(
      `SELECT weekly_amount
       FROM pension_rate_config
       WHERE household_type = 'single'
       ORDER BY effective_from DESC
       LIMIT 1`
    );
    if (r.rows[0]?.weekly_amount != null) {
      return { value: parseFloat(r.rows[0].weekly_amount), source: 'pension_rate_config' };
    }
  } catch (err) {
    // Table doesn't exist yet (Sheng's migration 007 not applied).
    // Fall through to the constant.
  }
  return { value: FALLBACK_PENSION_WEEKLY, source: 'fallback_constant' };
}

// Migration 030 pre-computes rent_affordability_score_pct as the
// inverse percentile of rent_to_pension_ratio across Victoria. The
// score is good for sorting (cheapest first surfaces the top) but
// every page-1 result naturally sits in the top decile, so using
// the percentile as the label printed "Good fit" on every row.
//
// The label below uses the absolute rent share (rent / income) and
// the standard housing-stress thresholds (30%, 45%) so the badge
// actually reflects whether the rent fits the user's budget.
function affordabilityLabel(shareRatio) {
  if (shareRatio == null || !Number.isFinite(shareRatio)) return null;
  if (shareRatio <= 0.30) return 'Good fit';
  if (shareRatio <= 0.45) return 'Moderate fit';
  return 'Tight fit';
}

function bucketForRent(rent, maxRent) {
  if (rent == null) return null;
  if (rent <= maxRent) return 'green';
  if (rent <= maxRent * 1.25) return 'amber';
  return 'red';
}

// SQL ORDER BY for the supported sort keys. The 'score' default is
// equivalent to "best fit": cheapest rent first, with deterministic
// alphabetical tiebreak on the SA2 name.
function sortClause(key) {
  if (key === 'rent_asc')  return 'am.median_weekly_rent ASC,  p.sa2_name ASC';
  if (key === 'rent_desc') return 'am.median_weekly_rent DESC, p.sa2_name ASC';
  if (key === 'name')      return 'p.sa2_name ASC';
  return 'am.median_weekly_rent ASC, p.sa2_name ASC';   // 'score' default
}

async function calculateAffordability(req, res, next) {
  try {
    const body = req.body || {};

    // Resolve income.
    let weeklyIncome = parseFloat(body.weekly_income);
    let incomeSource = 'user_provided';
    if (!Number.isFinite(weeklyIncome) || weeklyIncome <= 0) {
      const p = await getPensionWeekly();
      weeklyIncome = p.value;
      incomeSource = p.source === 'pension_rate_config'
        ? 'age_pension_single'
        : 'fallback';
    }

    // Resolve rent share (between 10% and 80%).
    let rentShare = parseFloat(body.max_rent_share);
    if (!Number.isFinite(rentShare) || rentShare <= 0) rentShare = DEFAULT_RENT_SHARE;
    rentShare = Math.min(0.80, Math.max(0.10, rentShare));

    const maxRent = weeklyIncome * rentShare;

    // Pagination + sort. Default behaviour returns ALL SA2s with rent
    // data (over and under budget both) sorted by best fit, paginated
    // 25 at a time. The frontend can request a different page size,
    // sort key or "in-budget only" filter.
    let page = parseInt(body.page, 10);
    if (!Number.isFinite(page) || page < 1) page = 1;
    let pageSize = parseInt(body.page_size, 10);
    if (!Number.isFinite(pageSize) || pageSize <= 0) pageSize = DEFAULT_PAGE_SIZE;
    pageSize = Math.min(MAX_PAGE_SIZE, pageSize);
    const offset = (page - 1) * pageSize;

    const sortKey = ALLOWED_SORTS.has(body.sort) ? body.sort : 'score';
    const orderBy = sortClause(sortKey);

    // Default is to include over-budget rows so users see the full
    // ladder of options. Pass include_over_budget:false to filter to
    // only in-budget areas (matches the old Iter 2 behaviour).
    const includeOver = body.include_over_budget !== false;

    // Pull SA2s with rent data. vacancy_rate included for AC2.2.3.
    // Iter 3 schema refactor (migration 029): lga_name now lives in
    // lga_dimension and is joined via sa2_lga_map.lga_code.
    const baseFrom = `
      FROM affordability_metrics am
      JOIN sa2_profile p ON p.sa2_code = am.sa2_code
      LEFT JOIN sa2_lga_map slm ON slm.sa2_code = p.sa2_code
      LEFT JOIN lga_dimension ld ON ld.lga_code = slm.lga_code
      WHERE am.median_weekly_rent IS NOT NULL
        AND am.median_weekly_rent > 0
        ${includeOver ? '' : 'AND am.median_weekly_rent <= $1'}
    `;

    const dataParams = includeOver
      ? [pageSize, offset]
      : [maxRent, pageSize, offset];

    const dataSql = `
      SELECT p.sa2_code, p.sa2_name,
             (SELECT postcode FROM sa2_postcode_map
              WHERE sa2_code = p.sa2_code
              ORDER BY postcode LIMIT 1) AS postcode,
             am.median_weekly_rent,
             am.vacancy_rate,
             am.rental_stress_pct,
             am.rent_affordability_score_pct,
             slm.lga_code, ld.lga_name
      ${baseFrom}
      ORDER BY ${orderBy}
      LIMIT $${dataParams.length - 1} OFFSET $${dataParams.length}
    `;

    const countSql = `SELECT COUNT(*)::int AS total ${baseFrom}`;
    const countParams = includeOver ? [] : [maxRent];

    const [result, countResult] = await Promise.all([
      db.query(dataSql, dataParams),
      db.query(countSql, countParams),
    ]);
    const totalResults = countResult.rows[0]?.total ?? 0;

    const results = result.rows.map(row => {
      const rent = parseFloat(row.median_weekly_rent);
      const share = rent / weeklyIncome;
      // Score is the pre-computed Victoria-wide percentile rank from
      // migration 030 (independent of the user's custom income, so
      // affordability comparisons stay consistent across users).
      const score = row.rent_affordability_score_pct != null
        ? Math.round(parseFloat(row.rent_affordability_score_pct))
        : null;
      const vacancy = row.vacancy_rate == null ? null : parseFloat(row.vacancy_rate);
      const stress  = row.rental_stress_pct == null ? null : parseFloat(row.rental_stress_pct);
      return {
        sa2_code: row.sa2_code,
        sa2_name: row.sa2_name,
        postcode: row.postcode,
        lga_name: row.lga_name,
        median_weekly_rent: rent,
        rent_to_income_ratio: Math.round(share * 1000) / 1000,
        rent_to_income_pct: Math.round(share * 100),
        score,
        label: affordabilityLabel(share),
        within_budget: rent <= maxRent,
        stress_flag: share > 0.30,
        vacancy_rate: vacancy,
        rental_stress_pct: stress,
      };
    });

    res.json({
      weekly_income:    Math.round(weeklyIncome * 100) / 100,
      income_source:    incomeSource,
      max_rent_share:   rentShare,
      max_weekly_rent:  Math.round(maxRent * 100) / 100,
      sort:             sortKey,
      include_over_budget: includeOver,
      page,
      page_size:        pageSize,
      total_results:    totalResults,
      total_pages:      Math.max(1, Math.ceil(totalResults / pageSize)),
      total_returned:   results.length,
      results,
    });
  } catch (err) {
    next(err);
  }
}

async function listAffordableAreas(req, res, next) {
  try {
    const maxRent = parseFloat(req.query.max_rent);
    if (!Number.isFinite(maxRent) || maxRent <= 0) {
      return res.status(400).json({ error: 'max_rent must be a positive number' });
    }
    let limit = parseInt(req.query.limit, 10);
    if (!Number.isFinite(limit) || limit <= 0) limit = DEFAULT_LIMIT;
    limit = Math.min(MAX_LIMIT, limit);

    const result = await db.query(
      `SELECT p.sa2_code, p.sa2_name, am.median_weekly_rent
       FROM affordability_metrics am
       JOIN sa2_profile p ON p.sa2_code = am.sa2_code
       WHERE am.median_weekly_rent IS NOT NULL
         AND am.median_weekly_rent > 0
       ORDER BY am.median_weekly_rent ASC
       LIMIT $1`,
      [limit]
    );

    const areas = result.rows.map(row => ({
      sa2_code: row.sa2_code,
      sa2_name: row.sa2_name,
      median_weekly_rent: parseFloat(row.median_weekly_rent),
      bucket: bucketForRent(parseFloat(row.median_weekly_rent), maxRent),
    }));

    res.json({ max_rent: maxRent, areas, total_returned: areas.length });
  } catch (err) {
    next(err);
  }
}

module.exports = { calculateAffordability, listAffordableAreas };
