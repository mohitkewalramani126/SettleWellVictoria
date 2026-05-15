-- =====================================================================
-- 015_iter3_anmol_renter_support_programs.sql
-- Iteration 3 — Yash (MDS), Poplytics TP-22
-- Epic 3.3 — AC3.3.1, AC3.3.2, AC3.3.3, AC3.3.6, AC3.3.7
--
-- PURPOSE:
--   Creates the renter_support_programs reference table and seeds it with
--   7 programs relevant to older Victorian renters. This table is read by:
--     POST /api/renter-support/eligibility  (filtered by eligibility_rules)
--     GET  /api/renter-support/programs     (unfiltered overview, AC3.3.6)
--
-- DEPENDENCY CHAIN:
--   No dependency on migrations 010–014. Safe to apply in any order.
--   Migration 025 (view_sa2_comparison) does not reference this table.
--
-- IDEMPOTENT: Yes — uses IF NOT EXISTS and ON CONFLICT DO NOTHING.
-- =====================================================================


-- ─────────────────────────────────────────────────────────────────────────────
-- 1. Table
-- ─────────────────────────────────────────────────────────────────────────────

CREATE TABLE IF NOT EXISTS renter_support_programs (
    program_id        SERIAL PRIMARY KEY,
    program_name      VARCHAR(150)  NOT NULL,
    provider          VARCHAR(150),
    program_type      VARCHAR(40)   CHECK (program_type IN (
                          'financial', 'housing', 'legal', 'social'
                      )),
    eligibility_rules JSONB         NOT NULL DEFAULT '{}',
    description       TEXT,
    apply_url         TEXT,
    contact_phone     VARCHAR(40),
    region_scope      VARCHAR(20)   -- 'national' | 'victoria' | 'lga:XXXXX'
);

COMMENT ON TABLE renter_support_programs IS
    'Reference data for the Older Renter Support Finder (Epic 3.3). '
    'Each row is one program. eligibility_rules JSONB is interpreted by '
    'renterSupportController.js to filter programs per user input. '
    'Owner: Anmol (MIT). Seeded by migration 014.';

COMMENT ON COLUMN renter_support_programs.eligibility_rules IS
    'JSONB schema used by the eligibility controller. '
    'Recognised keys: min_age (int|null), min_age_aboriginal (int|null), '
    'max_income_weekly_single (numeric|null), max_income_weekly_couple (numeric|null), '
    'tenancy_types (text[]), requires_centrelink_payment (bool), '
    'must_pay_rent_above_threshold (bool), rent_threshold_weekly (numeric), '
    'max_payment_weekly_single (numeric), max_payment_weekly_couple (numeric), '
    'payment_rate_per_dollar (numeric), requires_rental_hardship (bool), '
    'housing_need_required (bool), lga_specific (bool), '
    'eligible_lga_codes (text[]), notes (text). '
    'All keys are optional; null/absent = no restriction on that dimension.';

COMMENT ON COLUMN renter_support_programs.region_scope IS
    'Scope of eligibility: ''national'', ''victoria'', or ''lga:XXXXX'' '
    'where XXXXX is the lga_code from lga_dimension. '
    'Programs with lga_specific = true in eligibility_rules require further '
    'LGA filtering in the controller even when region_scope = ''victoria''.';


-- ─────────────────────────────────────────────────────────────────────────────
-- 2. Unique constraint to make INSERTs idempotent
-- ─────────────────────────────────────────────────────────────────────────────

DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM pg_constraint
        WHERE conname = 'uq_renter_program_name'
    ) THEN
        ALTER TABLE renter_support_programs
            ADD CONSTRAINT uq_renter_program_name UNIQUE (program_name);
    END IF;
END $$;


-- ─────────────────────────────────────────────────────────────────────────────
-- 3. Seed data — 7 programs
-- ─────────────────────────────────────────────────────────────────────────────

-- ── Program 1 ── Commonwealth Rent Assistance (CRA) ─────────────────────────
--
-- Source: https://www.servicesaustralia.gov.au/rent-assistance
-- 2024–25 rates (single, not sharing):
--   Minimum weekly rent to qualify  = $140.40 / 2 = $70.20
--   Maximum weekly payment (single) = $157.40 / 2 = $78.70
--   Maximum weekly payment (couple) = $148.30 / 2 = $74.15
--
-- CRA formula (controller should implement):
--   estimated_weekly = MIN( 0.75 * MAX(weekly_rent - rent_threshold_weekly, 0),
--                           max_payment_weekly_single )
--
-- NOTE: Not payable to public housing or Rent Assistance-exempt tenants.

INSERT INTO renter_support_programs
    (program_name, provider, program_type, eligibility_rules,
     description, apply_url, contact_phone, region_scope)
VALUES (
    'Commonwealth Rent Assistance',
    'Services Australia',
    'financial',
    '{
        "min_age": null,
        "max_income_weekly_single": null,
        "max_income_weekly_couple": null,
        "tenancy_types": ["private_rental", "community_housing", "rooming_house"],
        "requires_centrelink_payment": true,
        "must_pay_rent_above_threshold": true,
        "rent_threshold_weekly": 70.20,
        "max_payment_weekly_single": 78.70,
        "max_payment_weekly_couple": 74.15,
        "payment_rate_per_dollar": 0.75,
        "notes": "Paid automatically alongside a qualifying Centrelink payment (Age Pension, DSP, etc.). Not available to public housing tenants or those in Rent Assistance-exempt accommodation. Rates indexed March and September each year — check servicesaustralia.gov.au for current figures."
    }'::jsonb,
    'Ongoing fortnightly rent supplement paid automatically with your Centrelink payment '
    '(Age Pension, Disability Support Pension, etc.). For single pensioners paying above '
    'the minimum rent threshold, the payment is 75 cents for every dollar of rent above '
    'that threshold, up to a capped maximum. No separate application required if you are '
    'already receiving the Age Pension — Services Australia assesses CRA entitlement '
    'automatically when you advise them of your rent. Not available to public housing tenants.',
    'https://www.servicesaustralia.gov.au/rent-assistance',
    '13 23 00',
    'national'
) ON CONFLICT (program_name) DO NOTHING;


-- ── Program 2 ── Victorian Rental Assistance Fund (VRAF) ────────────────────
--
-- Source: https://www.housing.vic.gov.au/help-renting/rental-assistance
-- One-off emergency grant (up to ~$2,000) for renters in acute financial hardship.
-- Administered through accredited community agencies — applicant cannot apply directly
-- to DFFH. The agency worker submits on the renter's behalf after an assessment.

INSERT INTO renter_support_programs
    (program_name, provider, program_type, eligibility_rules,
     description, apply_url, contact_phone, region_scope)
VALUES (
    'Victorian Rental Assistance Fund',
    'Department of Families, Fairness and Housing (DFFH)',
    'financial',
    '{
        "min_age": null,
        "max_income_weekly_single": null,
        "max_income_weekly_couple": null,
        "tenancy_types": ["private_rental", "community_housing", "rooming_house"],
        "requires_centrelink_payment": false,
        "must_pay_rent_above_threshold": false,
        "requires_rental_hardship": true,
        "max_grant_amount": 2000,
        "notes": "Emergency grant — not ongoing assistance. Applied for through a registered community agency (Salvation Army, St Vincent de Paul, EACH, etc.), not directly through DFFH. Means-tested at the agency level."
    }'::jsonb,
    'Emergency one-off grant (up to $2,000) to help Victorian renters experiencing acute '
    'financial hardship — for example, to clear rent arrears and prevent eviction. '
    'You cannot apply directly to DFFH: you must contact an accredited community agency '
    '(Salvation Army, St Vincent de Paul, EACH, and others) who will assess your situation '
    'and submit an application on your behalf. Available to private renters, community '
    'housing tenants, and rooming house residents across Victoria.',
    'https://www.housing.vic.gov.au/help-renting/rental-assistance',
    '1800 825 955',
    'victoria'
) ON CONFLICT (program_name) DO NOTHING;


-- ── Program 3 ── HAAG Home at Last ──────────────────────────────────────────
--
-- Source: https://www.haag.org.au/home-at-last/
-- Housing for the Aged Action Group. Free, independent housing advocacy and case
-- management for older private renters facing insecurity or homelessness.
-- Eligibility: 55+ (or 45+ for Aboriginal/Torres Strait Islander people).

INSERT INTO renter_support_programs
    (program_name, provider, program_type, eligibility_rules,
     description, apply_url, contact_phone, region_scope)
VALUES (
    'HAAG Home at Last',
    'Housing for the Aged Action Group (HAAG)',
    'social',
    '{
        "min_age": 55,
        "min_age_aboriginal": 45,
        "max_income_weekly_single": null,
        "max_income_weekly_couple": null,
        "tenancy_types": ["private_rental", "rooming_house", "other"],
        "requires_centrelink_payment": false,
        "housing_insecurity_required": true,
        "notes": "Free and confidential. For older people in private rental who are facing housing insecurity, threatened with eviction, or experiencing homelessness. Does not assist public housing tenants (separate pathways exist for them)."
    }'::jsonb,
    'Free, confidential housing support service run by the Housing for the Aged Action Group '
    'for people aged 55 and over (45+ for Aboriginal and Torres Strait Islander people) '
    'who are renting privately and facing housing insecurity. HAAG provides independent '
    'advice, help understanding your legal rights as a renter, case management, practical '
    'support finding alternative housing options, and community peer support programs. '
    'HAAG is independent of government and is a strong advocate for older renters.',
    'https://www.haag.org.au/home-at-last/',
    '1300 765 178',
    'victoria'
) ON CONFLICT (program_name) DO NOTHING;


-- ── Program 4 ── Bond Loan Scheme ───────────────────────────────────────────
--
-- Source: https://www.housing.vic.gov.au/bond-loan
-- Interest-free loan equal to up to 4 weeks rent (the maximum bond under the
-- Residential Tenancies Act 1997 (Vic)). Repaid over up to 24 months via
-- Centrelink deductions or direct repayment. Income thresholds approximate
-- (current as of 2025 — confirm with DFFH at time of application).

INSERT INTO renter_support_programs
    (program_name, provider, program_type, eligibility_rules,
     description, apply_url, contact_phone, region_scope)
VALUES (
    'Bond Loan Scheme',
    'Department of Families, Fairness and Housing (DFFH)',
    'financial',
    '{
        "min_age": null,
        "max_income_weekly_single": 594,
        "max_income_weekly_couple": 924,
        "tenancy_types": ["private_rental", "community_housing"],
        "requires_centrelink_payment": false,
        "must_pay_rent_above_threshold": false,
        "notes": "Interest-free loan for rental bond. Loan amount = up to 4 weeks rent. Repaid over up to 24 months, often via automatic Centrelink deduction. Income thresholds indicative — confirm current limits with DFFH or 1800 825 955 at time of application."
    }'::jsonb,
    'Interest-free loan to cover your rental bond when moving into private or community housing. '
    'Under the Residential Tenancies Act 1997 (Vic), landlords can charge a maximum bond of '
    '4 weeks rent — the Bond Loan covers this full amount. You repay the loan over up to '
    '24 months in fortnightly instalments, often automatically deducted from Centrelink payments. '
    'Available to low-income Victorians who cannot afford the upfront bond. '
    'Apply through DFFH or a community housing provider.',
    'https://www.housing.vic.gov.au/bond-loan',
    '1800 825 955',
    'victoria'
) ON CONFLICT (program_name) DO NOTHING;


-- ── Program 5 ── Victorian Housing Register ──────────────────────────────────
--
-- Source: https://www.housing.vic.gov.au/apply-public-housing
-- Waitlist for both public housing (state-owned) and community housing
-- (not-for-profit managed). Priority status available for urgent need.
-- Metro wait: 5–10 years for general applicants; shorter in regional areas.

INSERT INTO renter_support_programs
    (program_name, provider, program_type, eligibility_rules,
     description, apply_url, contact_phone, region_scope)
VALUES (
    'Victorian Housing Register',
    'Homes Victoria',
    'housing',
    '{
        "min_age": null,
        "max_income_weekly_single": 594,
        "max_income_weekly_couple": 924,
        "tenancy_types": ["private_rental", "community_housing", "rooming_house", "other"],
        "requires_centrelink_payment": false,
        "housing_need_required": true,
        "notes": "Waiting list for public and community housing. Priority status granted for urgent housing need (including older people at risk of homelessness). Metro wait times can exceed 5 years for general applicants; regional areas typically shorter. Income thresholds indicative."
    }'::jsonb,
    'The Victorian Housing Register is the statewide waiting list for public housing '
    '(owned and managed by Homes Victoria) and community housing (managed by not-for-profit '
    'registered housing agencies). You can apply directly online via the DFFH website. '
    'Priority status is available for people with urgent housing need, including older '
    'people at risk of homelessness or escaping family violence — this significantly '
    'reduces waiting times. General applicants in metropolitan areas face long waits '
    '(often 5+ years); regional applicants typically wait less. There is no cost to apply.',
    'https://www.housing.vic.gov.au/apply-public-housing',
    '1800 825 955',
    'victoria'
) ON CONFLICT (program_name) DO NOTHING;


-- ── Program 6 ── Rooming House Outreach Program ──────────────────────────────
--
-- Source: DFFH-funded, delivered by agencies including Launch Housing, VincentCare,
-- and others depending on LGA. Available in selected metro LGAs only.
-- Helps rooming house residents understand their rights and connect to services.
-- region_scope = 'victoria' is the broadest accurate value; controller should
-- further restrict by checking eligibility_rules.lga_specific and the user's LGA.

INSERT INTO renter_support_programs
    (program_name, provider, program_type, eligibility_rules,
     description, apply_url, contact_phone, region_scope)
VALUES (
    'Rooming House Outreach Program',
    'Launch Housing / DFFH-funded community agencies',
    'social',
    '{
        "min_age": null,
        "max_income_weekly_single": null,
        "max_income_weekly_couple": null,
        "tenancy_types": ["rooming_house"],
        "requires_centrelink_payment": false,
        "lga_specific": true,
        "notes": "Available in selected LGAs only — primarily inner and middle Melbourne metro areas. Tenancy type must be rooming_house. Contact the provider to confirm coverage for the resident''s specific LGA before displaying this program."
    }'::jsonb,
    'Outreach support for people living in rooming houses, delivered by DFFH-funded '
    'community agencies including Launch Housing and VincentCare. Services include: '
    'explaining your rights under the Residential Tenancies Act, help with tenancy '
    'disputes, connection to health and social services, and support transitioning to '
    'more stable long-term housing. Only available in selected LGAs — primarily inner '
    'and middle Melbourne. Contact the service to check if they operate in your area '
    'before making a referral.',
    'https://launchhousing.org.au/housing/rooming-houses/',
    '1800 825 955',
    'victoria'
) ON CONFLICT (program_name) DO NOTHING;


-- ── Program 7 ── Older Persons High Rise Support Program ─────────────────────
--
-- Source: Port Phillip Community Group (PPCG) and inner-city equivalents.
-- Specifically for older residents (60+) in Homes Victoria public housing
-- high-rise towers in inner Melbourne. Covers social connection, service
-- navigation, and tenancy advocacy.
-- Eligible LGAs (approximate ARIA codes): City of Melbourne (24600),
-- Port Phillip (25080), Yarra (26090).
-- region_scope = 'victoria' used for query routing; lga_specific flag
-- and eligible_lga_codes in eligibility_rules drive controller filtering.

INSERT INTO renter_support_programs
    (program_name, provider, program_type, eligibility_rules,
     description, apply_url, contact_phone, region_scope)
VALUES (
    'Older Persons High Rise Support Program',
    'Port Phillip Community Group (PPCG)',
    'social',
    '{
        "min_age": 60,
        "max_income_weekly_single": null,
        "max_income_weekly_couple": null,
        "tenancy_types": ["community_housing", "other"],
        "requires_public_housing": true,
        "high_rise_only": true,
        "lga_specific": true,
        "eligible_lga_codes": ["24600", "25080", "26090"],
        "notes": "For older residents (60+) in Homes Victoria high-rise towers in inner Melbourne (City of Melbourne, Port Phillip, and Yarra LGAs only). Must be a public housing tenant in a high-rise tower — not applicable to low-rise public housing or private rental."
    }'::jsonb,
    'Dedicated support program for older people aged 60 and over living in Homes Victoria '
    'public housing high-rise towers in inner Melbourne. Services include social connection '
    'programs and activities within the building, help navigating health and community '
    'services, independent living support, and advocacy with Homes Victoria on tenancy '
    'and maintenance matters. Delivered by Port Phillip Community Group (PPCG) and '
    'equivalent providers in Yarra and City of Melbourne. Available only in high-rise '
    'towers in the City of Melbourne, Port Phillip, and Yarra LGA areas.',
    'https://ppcg.org.au',
    '03 9699 8177',
    'victoria'
) ON CONFLICT (program_name) DO NOTHING;


-- ─────────────────────────────────────────────────────────────────────────────
-- 4. Indexes
-- ─────────────────────────────────────────────────────────────────────────────

-- GIN index for JSONB containment queries in the eligibility controller:
-- e.g. WHERE eligibility_rules @> '{"tenancy_types": ["private_rental"]}'
CREATE INDEX IF NOT EXISTS idx_renter_programs_eligibility_gin
    ON renter_support_programs USING GIN (eligibility_rules);

-- B-tree on region_scope for GET /api/renter-support/programs?region=victoria
CREATE INDEX IF NOT EXISTS idx_renter_programs_region
    ON renter_support_programs (region_scope);

-- B-tree on program_type for AC3.3.7 type-filter queries
CREATE INDEX IF NOT EXISTS idx_renter_programs_type
    ON renter_support_programs (program_type);


-- ─────────────────────────────────────────────────────────────────────────────
-- 5. Sanity check
-- ─────────────────────────────────────────────────────────────────────────────

DO $$
DECLARE
    v_total     INT;
    v_financial INT;
    v_housing   INT;
    v_social    INT;
    v_national  INT;
    v_victoria  INT;
    v_cra_rules JSONB;
BEGIN
    SELECT COUNT(*)  INTO v_total     FROM renter_support_programs;
    SELECT COUNT(*)  INTO v_financial FROM renter_support_programs WHERE program_type = 'financial';
    SELECT COUNT(*)  INTO v_housing   FROM renter_support_programs WHERE program_type = 'housing';
    SELECT COUNT(*)  INTO v_social    FROM renter_support_programs WHERE program_type = 'social';
    SELECT COUNT(*)  INTO v_national  FROM renter_support_programs WHERE region_scope = 'national';
    SELECT COUNT(*)  INTO v_victoria  FROM renter_support_programs WHERE region_scope = 'victoria';

    -- Verify the CRA record has the payment formula fields the controller needs
    SELECT eligibility_rules INTO v_cra_rules
    FROM renter_support_programs
    WHERE program_name = 'Commonwealth Rent Assistance';

    RAISE NOTICE '--- Migration 014 sanity check ---';
    RAISE NOTICE 'Total programs : % (expected 7)', v_total;
    RAISE NOTICE 'financial: %  |  housing: %  |  social: %', v_financial, v_housing, v_social;
    RAISE NOTICE 'national: %   |  victoria: %', v_national, v_victoria;

    IF v_total < 7 THEN
        RAISE EXCEPTION 'Expected 7 programs, got %', v_total;
    END IF;

    IF v_financial < 3 THEN
        RAISE EXCEPTION 'Expected >= 3 financial programs, got %', v_financial;
    END IF;

    IF v_housing < 1 THEN
        RAISE EXCEPTION 'Expected >= 1 housing program, got %', v_housing;
    END IF;

    IF v_social < 2 THEN
        RAISE EXCEPTION 'Expected >= 2 social programs, got %', v_social;
    END IF;

    IF v_national < 1 THEN
        RAISE EXCEPTION 'Expected >= 1 national-scope program (CRA), got %', v_national;
    END IF;

    -- CRA formula fields must be present for the controller to compute estimates
    IF v_cra_rules IS NULL
       OR (v_cra_rules->>'rent_threshold_weekly')   IS NULL
       OR (v_cra_rules->>'max_payment_weekly_single') IS NULL
       OR (v_cra_rules->>'payment_rate_per_dollar')   IS NULL
    THEN
        RAISE EXCEPTION 'CRA eligibility_rules is missing required payment formula keys';
    END IF;

    RAISE NOTICE '✓ CRA payment formula keys present: threshold=%, max_single=%, rate=%',
        v_cra_rules->>'rent_threshold_weekly',
        v_cra_rules->>'max_payment_weekly_single',
        v_cra_rules->>'payment_rate_per_dollar';

    RAISE NOTICE '✓ Migration 014 complete.';
END $$;

-- ─────────────────────────────────────────────────────────────────────────────
-- Preview seeded programs (runs at migration time for confirmation)
-- ─────────────────────────────────────────────────────────────────────────────
SELECT
    program_id,
    program_name,
    program_type,
    region_scope,
    contact_phone
FROM renter_support_programs
ORDER BY program_id;
