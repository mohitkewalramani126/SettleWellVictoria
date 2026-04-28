import { onMounted, onUnmounted } from 'vue';

// Reveal-on-scroll helper for the iter 2 views. Adds the `visible`
// class to elements with `scroll-reveal` once they enter the viewport,
// then stops watching them. Pair with the matching CSS that fades from
// `opacity:0; translateY(24px)` to `1; 0`. Honours
// prefers-reduced-motion at the CSS level - this composable just
// flips the class.
//
// Critical detail: iter 2 views render their `.scroll-reveal` blocks
// inside `v-else-if="primary"` branches that only mount AFTER an API
// call resolves. A one-shot scan at onMounted misses those, leaving
// them stuck at opacity:0 and the page looking blank. We wire up a
// MutationObserver too so newly-added elements get observed on the
// next microtask. Both observers tear down on component unmount.
export function useScrollReveal(options = {}) {
  const {
    selector   = '.scroll-reveal',
    threshold  = 0.1,
    rootMargin = '0px 0px -40px 0px',
  } = options;

  let intersectionObserver = null;
  let mutationObserver     = null;

  onMounted(() => {
    if (typeof IntersectionObserver === 'undefined') {
      document.querySelectorAll(selector).forEach((el) => el.classList.add('visible'));
      return;
    }

    intersectionObserver = new IntersectionObserver(
      (entries) => {
        entries.forEach((entry) => {
          if (entry.isIntersecting) {
            entry.target.classList.add('visible');
            intersectionObserver.unobserve(entry.target);
          }
        });
      },
      { threshold, rootMargin }
    );

    const SEEN = new WeakSet();
    const observeIfNew = (el) => {
      if (!el || SEEN.has(el)) return;
      SEEN.add(el);
      intersectionObserver.observe(el);
    };
    const observeAll = (root) => {
      if (!root) return;
      if (root.matches?.(selector)) observeIfNew(root);
      root.querySelectorAll?.(selector).forEach(observeIfNew);
    };

    observeAll(document.body);

    if (typeof MutationObserver !== 'undefined') {
      mutationObserver = new MutationObserver((mutations) => {
        for (const m of mutations) {
          m.addedNodes.forEach((node) => {
            if (node.nodeType === 1) observeAll(node);
          });
        }
      });
      mutationObserver.observe(document.body, { childList: true, subtree: true });
    }
  });

  onUnmounted(() => {
    intersectionObserver?.disconnect();
    mutationObserver?.disconnect();
    intersectionObserver = null;
    mutationObserver = null;
  });
}
