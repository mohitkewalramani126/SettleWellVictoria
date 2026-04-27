import { onMounted } from 'vue';

// Reveal-on-scroll helper for the iter 2 views. Adds the `visible`
// class to elements with `scroll-reveal` once they enter the viewport,
// then stops watching them. Pair with the matching CSS that fades from
// `opacity:0; translateY(24px)` to `1; 0`. Honours
// prefers-reduced-motion at the CSS level - this composable just
// flips the class.
export function useScrollReveal(options = {}) {
  const {
    selector   = '.scroll-reveal',
    threshold  = 0.1,
    rootMargin = '0px 0px -40px 0px',
  } = options;

  onMounted(() => {
    if (typeof IntersectionObserver === 'undefined') {
      // Older browsers - just show everything immediately.
      document.querySelectorAll(selector).forEach((el) => el.classList.add('visible'));
      return;
    }

    const observer = new IntersectionObserver(
      (entries) => {
        entries.forEach((entry) => {
          if (entry.isIntersecting) {
            entry.target.classList.add('visible');
            observer.unobserve(entry.target);
          }
        });
      },
      { threshold, rootMargin }
    );

    document.querySelectorAll(selector).forEach((el) => observer.observe(el));
  });
}
