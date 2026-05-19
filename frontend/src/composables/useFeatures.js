// Single source of truth for the global feature set. Used by:
//   AppNavbar  — desktop mega-menu + mobile drawer
//   HomeView   — tools strip and priority cards
//   AreaDashboardView — contextual SA2 links
//
// SA2-contextual pages can pass an `sa2Code` so route params land on
// the user's current area where it makes sense.
//
// Each entry has: category (for navbar grouping), icon (SVG string),
// accent + light (consistent colour identity across cards and nav).

const ICON_AFFORD = '<svg viewBox="0 0 32 32" fill="none" aria-hidden="true"><rect x="3" y="3" width="26" height="26" rx="3" stroke="currentColor" stroke-width="2"/><text x="16" y="22" text-anchor="middle" font-family="Bitter,Georgia,serif" font-size="18" font-weight="700" fill="currentColor">$</text></svg>';
const ICON_SUPPORT = '<svg viewBox="0 0 32 32" fill="none" aria-hidden="true"><path d="M4 15 L16 5 L28 15 L28 28 L4 28 Z" stroke="currentColor" stroke-width="2"/><text x="16" y="25" text-anchor="middle" font-family="Bitter,Georgia,serif" font-size="13" font-weight="800" fill="currentColor">$</text></svg>';
const ICON_HEALTH  = '<svg viewBox="0 0 32 32" fill="none" aria-hidden="true"><path d="M13 4 L19 4 L19 13 L28 13 L28 19 L19 19 L19 28 L13 28 L13 19 L4 19 L4 13 L13 13 Z" fill="currentColor"/></svg>';
const ICON_COMMUNITY = '<svg viewBox="0 0 32 32" fill="none" aria-hidden="true"><circle cx="6" cy="16" r="4" fill="currentColor"/><circle cx="26" cy="8" r="4" fill="currentColor"/><circle cx="22" cy="25" r="4" fill="currentColor"/><line x1="6" y1="16" x2="26" y2="8" stroke="currentColor" stroke-width="1.6"/><line x1="6" y1="16" x2="22" y2="25" stroke="currentColor" stroke-width="1.6"/></svg>';
const ICON_CARE    = '<svg viewBox="0 0 32 32" fill="none" aria-hidden="true"><path d="M16 27 L7 18 C5 16 5 13 7 11 C9 9 12 9 14 11 L16 13 L18 11 C20 9 23 9 25 11 C27 13 27 16 25 18 Z" fill="currentColor"/></svg>';

export function useFeatures(sa2Code = null) {
  const code = sa2Code && /^\d{9}$/.test(String(sa2Code))
    ? String(sa2Code)
    : null;

  return [
    {
      key:         'affordability',
      label:       'Rent & Budget',
      description: 'See how far the Age Pension stretches in any Victorian area.',
      icon:        ICON_AFFORD,
      accent:      '#A05010',
      light:       '#FBF0E4',
      category:    'money',
      to:          { name: 'affordability' },
    },
    {
      key:         'support',
      label:       'Renter Support',
      description: 'Rent rebates and support programs for older Australians.',
      icon:        ICON_SUPPORT,
      accent:      '#5C4030',
      light:       '#F2EBE5',
      category:    'money',
      to:          { name: 'renter-support' },
    },
    {
      key:         'health-gap',
      label:       'Healthcare Access',
      description: 'GP, hospital, pharmacy and aged care coverage near any area.',
      icon:        ICON_HEALTH,
      accent:      '#256840',
      light:       '#E8F3EE',
      category:    'health',
      to:          code
        ? { name: 'health-gap', params: { sa2_code: code } }
        : { name: 'health-gap' },
    },
    {
      key:         'isolation',
      label:       'Community Life',
      description: 'Connectedness scores, volunteering rates and local venues.',
      icon:        ICON_COMMUNITY,
      accent:      '#2D6A4F',
      light:       '#E6F2EC',
      category:    'community',
      to:          code
        ? { name: 'isolation', params: { sa2_code: code } }
        : { name: 'isolation' },
    },
    {
      key:         'care',
      label:       'Care Advisor',
      description: 'A short quiz that points you to the right care service.',
      icon:        ICON_CARE,
      accent:      '#7A2C1E',
      light:       '#F5E8E5',
      category:    'community',
      to:          { name: 'care-navigator' },
    },
  ];
}
