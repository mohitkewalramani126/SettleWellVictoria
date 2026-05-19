// Single source of truth for the global feature set. Used by:
//   AppNavbar  — desktop mega-menu + mobile drawer
//   HomeView   — tools strip and priority cards
//   AreaDashboardView — contextual SA2 links
//
// SA2-contextual pages can pass an `sa2Code` so route params land on
// the user's current area where it makes sense.
//
// Each entry has a `category` so the navbar can group them without
// duplicating the list. Categories: money · health · community.
export function useFeatures(sa2Code = null) {
  const code = sa2Code && /^\d{9}$/.test(String(sa2Code))
    ? String(sa2Code)
    : null;

  return [
    {
      key:         'affordability',
      label:       'Rent & Budget',
      description: 'See how far the Age Pension stretches in any Victorian area.',
      icon:        '$',
      category:    'money',
      to:          { name: 'affordability' },
    },
    {
      key:         'support',
      label:       'Renter Support',
      description: 'Rent rebates and support programs for older Australians.',
      icon:        '⊕',
      category:    'money',
      to:          { name: 'renter-support' },
    },
    {
      key:         'health-gap',
      label:       'Healthcare Access',
      description: 'GP, hospital, pharmacy and aged care coverage near any area.',
      icon:        '+',
      category:    'health',
      to:          code
        ? { name: 'health-gap', params: { sa2_code: code } }
        : { name: 'health-gap' },
    },
    {
      key:         'isolation',
      label:       'Community Life',
      description: 'Connectedness scores, volunteering rates and local venues.',
      icon:        '◇',
      category:    'community',
      to:          code
        ? { name: 'isolation', params: { sa2_code: code } }
        : { name: 'isolation' },
    },
    {
      key:         'care',
      label:       'Care Advisor',
      description: 'A short quiz that points you to the right care service.',
      icon:        '?',
      category:    'community',
      to:          { name: 'care-navigator' },
    },
  ];
}
