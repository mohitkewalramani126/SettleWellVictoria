const db = require('../db');

// ─────────────────────────────────────────────────────────────────────────────
// Eligibility filtering for the Older Renter Support Finder (Epic 3.3).
//
// Reads renter_support_programs (migration 015). Each program carries a JSONB
// eligibility_rules object whose recognised keys are documented in the migration
// comment. This module interprets those keys against a user's situation and
// returns the subset of programs the user might qualify for, with a CRA
// payment estimate where applicable.
//
// Privacy note: weekly_income is treated as PII. It is held in memory for the
// duration of the request and never written to logs or persisted.
// ─────────────────────────────────────────────────────────────────────────────

const CENTRELINK_INCOME_SOURCES = new Set(['age_pension', 'part_pension_super']);
const RENTAL_STRESS_THRESHOLD_PCT = 30;

async function fetchAllPrograms({ region } = {}) {
  if (region) {
    const result = await db.query(
      `SELECT * FROM renter_support_programs
       WHERE region_scope = $1 OR region_scope = 'national'
       ORDER BY program_id`,
      [region]
    );
    return result.rows;
  }
  const result = await db.query(
    `SELECT * FROM renter_support_programs ORDER BY program_id`
  );
  return result.rows;
}

async function resolveLga(sa2Code) {
  if (!sa2Code) return null;
  // Migration 029 dropped sa2_lga_map.lga_name; join lga_dimension
  // on lga_code for the name now.
  const result = await db.query(
    `SELECT slm.lga_code, ld.lga_name
     FROM sa2_lga_map slm
     LEFT JOIN lga_dimension ld ON ld.lga_code = slm.lga_code
     WHERE slm.sa2_code = $1`,
    [sa2Code]
  );
  return result.rows[0] || null;
}

function programInScope(program, lgaCode) {
  const scope = program.region_scope;
  if (!scope) return true;
  if (scope === 'national') return true;
  if (scope === 'victoria') return true;
  if (scope.startsWith('lga:')) {
    return scope.slice(4) === lgaCode;
  }
  return false;
}

function userMeetsAge(rules, userAge, isAboriginal) {
  const min = isAboriginal && rules.min_age_aboriginal != null
    ? rules.min_age_aboriginal
    : rules.min_age;
  if (min == null) return true;
  if (userAge == null) return true; // unknown age - don't exclude, just include
  return userAge >= min;
}

function userMeetsTenancy(rules, tenancyType) {
  if (!Array.isArray(rules.tenancy_types) || rules.tenancy_types.length === 0) {
    return true;
  }
  return rules.tenancy_types.includes(tenancyType);
}

function userMeetsIncome(rules, weeklyIncome, householdType) {
  const cap = householdType === 'couple'
    ? rules.max_income_weekly_couple
    : rules.max_income_weekly_single;
  if (cap == null) return true;
  if (weeklyIncome == null) return true;
  return weeklyIncome <= cap;
}

function userMeetsCentrelink(rules, incomeSource) {
  if (!rules.requires_centrelink_payment) return true;
  return CENTRELINK_INCOME_SOURCES.has(incomeSource);
}

function userMeetsRentThreshold(rules, weeklyRent) {
  if (!rules.must_pay_rent_above_threshold) return true;
  const threshold = rules.rent_threshold_weekly;
  if (threshold == null) return true;
  return weeklyRent != null && weeklyRent > threshold;
}

function userMeetsLgaSpecific(rules, lgaCode) {
  if (!rules.lga_specific) return true;
  if (!Array.isArray(rules.eligible_lga_codes) || rules.eligible_lga_codes.length === 0) {
    return true;
  }
  return lgaCode != null && rules.eligible_lga_codes.includes(lgaCode);
}

// CRA estimate per Services Australia formula. Single-rate only - couple rate
// is exposed via the rules JSONB if a future request needs it.
function craEstimate(rules, weeklyRent, householdType) {
  const threshold = parseFloat(rules.rent_threshold_weekly);
  const maxSingle = parseFloat(rules.max_payment_weekly_single);
  const maxCouple = parseFloat(rules.max_payment_weekly_couple);
  const rate = parseFloat(rules.payment_rate_per_dollar);
  const cap = householdType === 'couple' ? maxCouple : maxSingle;
  if (![threshold, cap, rate].every(Number.isFinite) || weeklyRent == null) return null;
  const above = Math.max(weeklyRent - threshold, 0);
  const est = Math.min(rate * above, cap);
  return Math.round(est * 100) / 100;
}

// Short, plain-language sentence explaining why a program might apply.
// The cards show this directly under the program name (handover §10.5).
function whyEligible(program, ctx) {
  const rules = program.eligibility_rules || {};
  const pieces = [];

  if (rules.min_age != null) {
    pieces.push(`You are ${ctx.userAge ?? '55+'} which meets the minimum age`);
  }
  if (CENTRELINK_INCOME_SOURCES.has(ctx.incomeSource) && rules.requires_centrelink_payment) {
    pieces.push('you receive a qualifying Centrelink payment');
  }
  if (rules.must_pay_rent_above_threshold && ctx.weeklyRent > (rules.rent_threshold_weekly || 0)) {
    pieces.push(`your rent of $${ctx.weeklyRent}/week is above the minimum threshold`);
  }
  if (rules.tenancy_types?.includes(ctx.tenancyType)) {
    pieces.push(`you rent ${friendlyTenancy(ctx.tenancyType)}`);
  }

  if (pieces.length === 0) {
    return 'Based on the information you provided.';
  }
  // Capitalise first letter only and join naturally.
  const text = pieces.join(' and ');
  return text.charAt(0).toUpperCase() + text.slice(1) + '.';
}

function friendlyTenancy(t) {
  if (t === 'private_rental') return 'privately';
  if (t === 'community_housing') return 'in community housing';
  if (t === 'rooming_house') return 'in a rooming house';
  return 'your home';
}

function shapeProgram(program, ctx, estimate) {
  return {
    program_id:              program.program_id,
    program_name:            program.program_name,
    provider:                program.provider,
    program_type:            program.program_type,
    description:             program.description,
    apply_url:               program.apply_url,
    contact_phone:           program.contact_phone,
    region_scope:            program.region_scope,
    estimated_amount_weekly: estimate,
    why_eligible:            whyEligible(program, ctx),
  };
}

async function findEligible(input) {
  const {
    income_source: incomeSource,
    weekly_income: weeklyIncome,
    weekly_rent: weeklyRent,
    tenancy_type: tenancyType,
    sa2_code: sa2Code,
    user_age: userAge = null,
    is_aboriginal: isAboriginal = false,
    household_type: householdType = 'single',
  } = input;

  const ctx = { incomeSource, weeklyIncome, weeklyRent, tenancyType, userAge, householdType };

  const [allPrograms, lga] = await Promise.all([
    fetchAllPrograms(),
    resolveLga(sa2Code),
  ]);

  const lgaCode = lga?.lga_code || null;

  const eligible = allPrograms
    .filter(p => programInScope(p, lgaCode))
    .filter(p => {
      const rules = p.eligibility_rules || {};
      return (
        userMeetsAge(rules, userAge, isAboriginal) &&
        userMeetsTenancy(rules, tenancyType) &&
        userMeetsIncome(rules, weeklyIncome, householdType) &&
        userMeetsCentrelink(rules, incomeSource) &&
        userMeetsRentThreshold(rules, weeklyRent) &&
        userMeetsLgaSpecific(rules, lgaCode)
      );
    })
    .map(p => {
      const estimate = p.program_name === 'Commonwealth Rent Assistance'
        ? craEstimate(p.eligibility_rules, weeklyRent, householdType)
        : null;
      return shapeProgram(p, ctx, estimate);
    });

  const rentToIncomePct = weeklyIncome > 0
    ? Math.round((weeklyRent / weeklyIncome) * 1000) / 10
    : null;

  return {
    user_lga_code: lgaCode,
    user_lga_name: lga?.lga_name || null,
    rent_to_income_pct: rentToIncomePct,
    rental_stress_flag: rentToIncomePct != null && rentToIncomePct > RENTAL_STRESS_THRESHOLD_PCT,
    programs: eligible,
  };
}

async function listPrograms({ region, type } = {}) {
  const rows = await fetchAllPrograms({ region });
  const filtered = type ? rows.filter(r => r.program_type === type) : rows;
  return filtered.map(p => ({
    program_id:    p.program_id,
    program_name:  p.program_name,
    provider:      p.provider,
    program_type:  p.program_type,
    description:   p.description,
    apply_url:     p.apply_url,
    contact_phone: p.contact_phone,
    region_scope:  p.region_scope,
  }));
}

module.exports = { findEligible, listPrograms };
