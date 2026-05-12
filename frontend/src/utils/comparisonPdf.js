/**
 * Triggers the browser print dialog for the comparison view.
 * The @media print styles in ComparisonView.vue handle layout.
 * Upgrade to jsPDF only if Shunda's testing flags print issues.
 */
export function printComparison() {
  window.print()
}