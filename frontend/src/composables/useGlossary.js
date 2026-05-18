// Single source of truth for every defined term across the site.
// GlossaryTerm.vue reads the `short` text for its inline popover.
// GlossaryView.vue reads `long` (or `short` as fallback) for the full
// page listing. `title` is the spelled-out form shown as a sub-line.
//
// Keys are short, stable, used in URL hashes (e.g. /glossary#term-sa2)
// and as the prop on every <GlossaryTerm term-key="sa2"> usage.

export const GLOSSARY_TERMS = {

  sa2: {
    label: 'SA2',
    title: 'Statistical Area Level 2',
    short:
      'A small statistical area used by the Australian Bureau of ' +
      'Statistics. Roughly suburb-sized (about 9,000 people on average).',
    long:
      'Statistical Area Level 2 is the smallest unit the ABS publishes ' +
      'most Census data for. Victoria has about 525 SA2s, each covering ' +
      '3,000 to 25,000 residents. Most of the figures on SettleWell ' +
      '(population, income, rent, community scores) are reported at SA2 ' +
      'level so you can compare like-for-like.',
  },

  lga: {
    label: 'LGA',
    title: 'Local Government Area',
    short:
      'A council district (like Ballarat, Yarra Ranges or Greater ' +
      'Geelong). Victoria has 79 LGAs.',
    long:
      'Local Government Areas are the boundaries Victorian councils run. ' +
      'Crime data, aged-care places and DFFH rent figures are published ' +
      'at LGA level rather than SA2, so anything on SettleWell labelled ' +
      "LGA-level applies the same number to every SA2 inside that " +
      "council district.",
  },

  seifa: {
    label: 'SEIFA',
    title: 'Socio-Economic Indexes for Areas',
    short:
      'ABS indexes that rank areas on disadvantage and advantage using ' +
      'Census data on income, education, employment and housing.',
    long:
      'SEIFA is a set of four indexes the ABS publishes after every ' +
      'Census. We mostly use IRSD (Index of Relative Socio-Economic ' +
      'Disadvantage). A higher SEIFA means less disadvantage. The number ' +
      "is a state-wide percentile; an area at the 70th percentile is " +
      'better-off than 70% of Victorian areas on those measures.',
  },

  irsd: {
    label: 'IRSD',
    title: 'Index of Relative Socio-Economic Disadvantage',
    short:
      'One of the four SEIFA indexes. Higher means less disadvantage. ' +
      'Built from Census data on low income, low education, unemployment ' +
      'and crowded housing.',
  },

  ccs: {
    label: 'CCS',
    title: 'Community Connectedness Score',
    short:
      'A score from 0 to 100 showing how supported people are likely to feel in an ' +
      'area. Combines volunteering, lone-person households, community ' +
      'venues and transport frequency.',
    long:
      "Community Connectedness Score blends four state-wide rankings: " +
      'volunteering rate (25%), share of people living alone (20%), ' +
      'count of community places like libraries and clubs (35%) and ' +
      'public-transport frequency (20%). A higher score points to more ' +
      "active community life, but it's a starting point, not a guarantee.",
  },

  was: {
    label: 'WAS',
    title: 'Wellbeing Access Score',
    short:
      'A score from 0 to 100 for how reachable everyday services are: GPs, ' +
      'pharmacies, hospitals, aged care, libraries and transport.',
  },

  percentile: {
    label: 'Percentile',
    short:
      'A rank from 0 to 100 that says how this area compares to every ' +
      'other Victorian SA2. 70 means it sits in the top 30%; 20 means ' +
      'the bottom 20%.',
    long:
      'Percentile is a way to compare numbers that are otherwise hard ' +
      'to read. Saying an area is at the 70th percentile for ' +
      'volunteering means 70% of Victorian areas volunteer less. The ' +
      'measure stays stable even when the underlying numbers shift each ' +
      'year, which is why most scores on SettleWell are percentile-ranked.',
  },

  age_pension: {
    label: 'Age Pension',
    short:
      "Centrelink's main payment for older Australians, indexed twice a " +
      'year. Used as the default income on the budget calculator.',
    long:
      'The Age Pension is paid by Services Australia to eligible people ' +
      'over the qualifying age. The rate changes every March and ' +
      'September. SettleWell uses the current single-rate basic pension ' +
      'as the default income on the Rent & Budget tool. Change it to ' +
      'a custom number any time you like.',
  },

  rent_share: {
    label: 'Rent share',
    short:
      'Median weekly rent expressed as a share of your weekly income. ' +
      '30% is the housing-stress threshold for low-income households.',
    long:
      "We use the phrase 'rent as a share of your income' across the " +
      'site. 30% is the standard housing-stress cutoff used by DFFH; ' +
      "anything above 30% is generally considered unaffordable for " +
      'someone on a low or fixed income like the Age Pension.',
  },

  cluster: {
    label: 'Community cluster',
    short:
      'A grouping of Victorian SA2s that look similar on connectedness, ' +
      'wellbeing access, transport and community venues. We use five ' +
      'clusters.',
    long:
      "The community cluster comes from a k-means model that groups " +
      'Victorian SA2s by their wellbeing, connectedness, transport and ' +
      'community-venue profile. Five clusters cover the state. Areas in ' +
      "the same cluster won't be identical, but they sit in roughly the " +
      'same neighbourhood on those measures.',
  },

  future_demand: {
    label: 'Future Demand',
    short:
      'A 2026 forecast of pressure on GPs, hospitals, aged care and ' +
      'pharmacies, based on projected over-65 population growth.',
    long:
      'The Future Demand layer is a 2026 forecast of pressure on health ' +
      'services. Built in-house from an ensemble model using Extra Trees, ' +
      'Random Forest and Gradient Boosting. Categories are Very High, High, ' +
      'Moderate and Low, based on projected over-65 ' +
      'population growth and current service capacity per 1,000 elderly ' +
      'residents.',
  },

  abs_census: {
    label: 'ABS Census',
    title: 'Australian Bureau of Statistics, Census 2021',
    short:
      'The five-yearly national headcount, run by the ABS. Population, ' +
      'income, household composition and chronic-condition data on the ' +
      "site come from the 2021 Census.",
  },

  aihw: {
    label: 'AIHW',
    title: 'Australian Institute of Health and Welfare',
    short:
      'Federal agency that publishes data on hospital activity, health ' +
      'service use and aged-care outcomes. Most of the healthcare ' +
      'figures on the site come from the AIHW 2024 release.',
  },

  dffh: {
    label: 'DFFH',
    title: 'Department of Families, Fairness and Housing (Victoria)',
    short:
      'Victorian government department that publishes the quarterly ' +
      'Rental Report. The September 2025 release is the rent figures ' +
      'shown on the site.',
  },

  nhsd: {
    label: 'NHSD',
    title: 'National Health Services Directory',
    short:
      'National register of GP clinics, pharmacies, hospitals, ' +
      'community-health centres and aged-care facilities. Drives the ' +
      'healthcare facility counts and pins on the map.',
  },

  cra: {
    label: 'CRA',
    title: 'Commonwealth Rent Assistance',
    short:
      'A fortnightly Centrelink supplement paid on top of the Age ' +
      "Pension if you're renting privately and meet the rent threshold.",
    long:
      'Commonwealth Rent Assistance is a Centrelink top-up for renters ' +
      'on certain payments, including the Age Pension. The Renter ' +
      "Support tool shows an estimate of what you might receive, but " +
      "Services Australia's calculator is the authoritative source.",
  },

  haag: {
    label: 'HAAG',
    title: 'Housing for the Aged Action Group',
    short:
      'A Victorian non-profit that runs free, independent housing ' +
      'support for older renters. Reach them on 1300 765 178.',
  },

};

export function useGlossary() {
  return {
    terms: GLOSSARY_TERMS,
    get(key) {
      return GLOSSARY_TERMS[key] || null;
    },
  };
}
