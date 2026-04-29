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
const DEFAULT_LIMIT = 50;
const MAX_LIMIT = 200;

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

function affordabilityScore(rentShare) {
  // 0.25 share or less = 100, 0.85 share or more = 0. Linear in between.
  // Mirrors the score used on the area dashboard so labels match.
  if (rentShare == null) return null;
  const score = Math.round(((0.85 - rentShare) / (0.85 - 0.25)) * 100);
  return Math.min(100, Math.max(0, score));
}

function affordabilityLabel(score) {
  if (score == null) return null;
  if (score >= 70) return 'Good fit';
  if (score >= 45) return 'Moderate fit';
  return 'Tight fit';
}

function bucketForRent(rent, maxRent) {
  if (rent == null) return null;
  if (rent <= maxRent) return 'green';
  if (rent <= maxRent * 1.25) return 'amber';
  return 'red';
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

    // Limit + include-over-budget toggle.
    let limit = parseInt(body.limit, 10);
    if (!Number.isFinite(limit) || limit <= 0) limit = DEFAULT_LIMIT;
    limit = Math.min(MAX_LIMIT, limit);

    const includeOver = body.include_over_budget === true;

    // Pull SA2s with rent data. vacancy_rate included for AC2.2.3.
    // Iter 2 schema refactor: postcode + lga_name come from
    // sa2_postcode_map / sa2_lga_map, not sa2_profile.
    const sql = `
      SELECT p.sa2_code, p.sa2_name,
             (SELECT postcode FROM sa2_postcode_map
              WHERE sa2_code = p.sa2_code
              ORDER BY postcode LIMIT 1) AS postcode,
             am.median_weekly_rent,
             am.vacancy_rate,
             am.rental_stress_pct,
             slm.lga_code, slm.lga_name
      FROM affordability_metrics am
      JOIN sa2_profile p ON p.sa2_code = am.sa2_code
      LEFT JOIN sa2_lga_map slm ON slm.sa2_code = p.sa2_code
      WHERE am.median_weekly_rent IS NOT NULL
        AND am.median_weekly_rent > 0
        ${includeOver ? '' : 'AND am.median_weekly_rent <= $1'}
      ORDER BY am.median_weekly_rent ASC
      LIMIT ${includeOver ? '$1' : '$2'}
    `;

    const params = includeOver ? [limit] : [maxRent, limit];
    const result = await db.query(sql, params);

    const results = result.rows.map(row => {
      const rent = parseFloat(row.median_weekly_rent);
      const share = rent / weeklyIncome;
      const score = affordabilityScore(share);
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
        label: affordabilityLabel(score),
        within_budget: rent <= maxRent,
        stress_flag: share > 0.30,
        vacancy_rate: vacancy,
        rental_stress_pct: stress,
      };
    });

    res.json({
      weekly_income: Math.round(weeklyIncome * 100) / 100,
      income_source: incomeSource,
      max_rent_share: rentShare,
      max_weekly_rent: Math.round(maxRent * 100) / 100,
      results,
      total_returned: results.length,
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
