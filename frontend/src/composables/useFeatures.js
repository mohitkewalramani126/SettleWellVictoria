// Single source of truth for the global feature set, used by AppNavbar
// (desktop button row + mobile hamburger) and the home page tools
// section. SA2-contextual pages can pass an `sa2Code` so the routes
// land on the user's current area where it makes sense to do so.
//
// Labels are two-word so the nav is unambiguous for first-time
// visitors; the `description` is surfaced as a tooltip/aria-label
// for additional context. Compare lives in the nav as a dedicated
// shortlist trigger, not here.
export function useFeatures(sa2Code = null) {
  const code = sa2Code && /^\d{9}$/.test(String(sa2Code))
    ? String(sa2Code)
    : null;

  return [
    {
      key: 'map',
      label: 'Explore Map',
      description: 'Browse every Victorian area on the map.',
      to: { name: 'map' },
    },
    {
      key: 'affordability',
      label: 'Rent & Budget',
      description: 'See how far the Age Pension stretches.',
      to: { name: 'affordability' },
    },
    {
      key: 'isolation',
      label: 'Community Life',
      description: 'Community life and isolation risk by area.',
      to: code
        ? { name: 'isolation', params: { sa2_code: code } }
        : { name: 'isolation' },
    },
    {
      key: 'health-gap',
      label: 'Healthcare Access',
      description: 'GP, hospital, pharmacy and aged care nearby.',
      to: code
        ? { name: 'health-gap', params: { sa2_code: code } }
        : { name: 'health-gap' },
    },
    {
      key: 'care',
      label: 'Care Advisor',
      description: 'A short quiz that points to the right care service.',
      to: { name: 'care-navigator' },
    },
    {
      key: 'support',
      label: 'Renter Support',
      description: 'Rent rebates and help for older Australians.',
      to: { name: 'renter-support' },
    },
  ];
}
