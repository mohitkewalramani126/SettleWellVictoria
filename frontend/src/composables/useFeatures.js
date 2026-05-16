// Single source of truth for the global feature set, used by AppNavbar
// (desktop button row + mobile hamburger) and the home page tools
// section. SA2-contextual pages can pass an `sa2Code` so the routes
// land on the user's current area where it makes sense to do so.
//
// Labels are deliberately single-word so the nav reads at a glance;
// the `description` is surfaced as a tooltip/aria-label so a first
// time visitor understands what each one is for. Compare lives in the
// nav as a dedicated shortlist trigger, not here.
export function useFeatures(sa2Code = null) {
  const code = sa2Code && /^\d{9}$/.test(String(sa2Code))
    ? String(sa2Code)
    : null;

  return [
    {
      key: 'map',
      label: 'Explore',
      description: 'Browse every Victorian area on the map.',
      to: { name: 'map' },
    },
    {
      key: 'affordability',
      label: 'Budget',
      description: 'See how far the Age Pension stretches.',
      to: { name: 'affordability' },
    },
    {
      key: 'isolation',
      label: 'Connect',
      description: 'Community life and isolation risk by area.',
      to: code
        ? { name: 'isolation', params: { sa2_code: code } }
        : { name: 'isolation' },
    },
    {
      key: 'health-gap',
      label: 'Coverage',
      description: 'GP, hospital, pharmacy and aged care nearby.',
      to: code
        ? { name: 'health-gap', params: { sa2_code: code } }
        : { name: 'health-gap' },
    },
    {
      key: 'care',
      label: 'Guide',
      description: 'A short quiz that points to the right care service.',
      to: { name: 'care-navigator' },
    },
    {
      key: 'support',
      label: 'Support',
      description: 'Rent rebates and help for older Australians.',
      to: { name: 'renter-support' },
    },
  ];
}
