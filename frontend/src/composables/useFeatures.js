// Single source of truth for the global feature set, used by AppNavbar
// (desktop button row + mobile hamburger) and the home page tools
// section. SA2-contextual pages can pass an `sa2Code` so the routes
// land on the user's current area where it makes sense to do so.
export function useFeatures(sa2Code = null) {
  const code = sa2Code && /^\d{9}$/.test(String(sa2Code))
    ? String(sa2Code)
    : null;

  return [
    { key: 'map',           label: 'Map',          to: { name: 'map' } },
    { key: 'isolation',     label: 'Isolation',    to: code
        ? { name: 'isolation', params: { sa2_code: code } }
        : { name: 'isolation' } },
    { key: 'affordability', label: 'Calculator',   to: { name: 'affordability' } },
    { key: 'health-gap',    label: 'Health gap',   to: code
        ? { name: 'health-gap', params: { sa2_code: code } }
        : { name: 'health-gap' } },
    { key: 'care',          label: 'Care',         to: { name: 'care-navigator' } },
  ];
}
