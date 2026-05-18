<template>
  <!-- Skip link: visually hidden until focused via keyboard -->
  <a href="#main-content" class="skip-link">Skip to main content</a>

  <nav class="navbar" :aria-label="ariaLabel">
    <div class="nav-left">
      <RouterLink to="/" class="nav-logo-link" aria-label="SettleWell Victoria - home">
        <img
          src="/logo.jpeg"
          alt="SettleWell Victoria"
          :width="logoWidth"
          :height="logoHeight"
          fetchpriority="high"
          class="nav-logo-img"
        />
      </RouterLink>
      <slot name="left" />
    </div>

    <div class="nav-right">
      <!-- View-specific extras (badges, page titles etc) sit here. -->
      <slot name="right" />

      <!-- Shortlist trigger - always present so the user can reopen
           the drawer from any page after adding areas. -->
      <button
        type="button"
        class="shortlist-trigger"
        :class="{ 'has-items': shortlist.count.value > 0 }"
        :aria-label="`Open comparison shortlist (${shortlist.count.value} of ${shortlist.MAX_CODES})`"
        @click="drawerOpen = true"
      >
        <span class="trigger-icon" aria-hidden="true">⇆</span>
        <span class="trigger-label">Compare</span>
        <span
          v-if="shortlist.count.value > 0"
          class="trigger-badge"
          aria-hidden="true"
        >{{ shortlist.count.value }}</span>
      </button>

      <!-- Global feature switcher - always present so users can hop
           between Map, Isolation, Calculator, Health gap and Care
           from any page. Wraps onto two rows on tablet widths and
           collapses into a hamburger below 960px. -->
      <ul
        v-if="resolvedFeatures.length && !hideFeatures"
        class="features-nav"
        aria-label="Tools"
      >
        <li v-for="f in resolvedFeatures" :key="f.key">
          <RouterLink
            :to="f.to"
            class="feature-link"
            :class="{ active: isActive(f) }"
            :aria-current="isActive(f) ? 'page' : null"
            :aria-label="f.description ? `${f.label}: ${f.description}` : f.label"
            :title="f.description || null"
          >{{ f.label }}</RouterLink>
        </li>
      </ul>

      <!-- Hamburger trigger - visible on mobile widths. Opens a
           sheet that lists every feature plus any view-specific
           menu links (e.g. home-page anchors). -->
      <button
        v-if="hasMobileMenu"
        ref="hamburgerBtn"
        class="hamburger"
        :class="{ open: menuOpen }"
        :aria-expanded="String(menuOpen)"
        aria-controls="mobile-menu"
        :aria-label="menuOpen ? 'Close menu' : 'Open menu'"
        @click="toggleMenu"
        @keydown.escape="closeMenu"
      >
        <span class="bar bar-1" aria-hidden="true"></span>
        <span class="bar bar-2" aria-hidden="true"></span>
        <span class="bar bar-3" aria-hidden="true"></span>
      </button>
    </div>

    <!-- Mobile dropdown sheet -->
    <Transition name="menu-drop">
      <div
        v-if="menuOpen"
        id="mobile-menu"
        ref="menuDropdown"
        class="mobile-menu"
        role="navigation"
        aria-label="Site navigation"
        @keydown.escape="closeMenu"
      >
        <p v-if="resolvedFeatures.length" class="mobile-section-label">Tools</p>
        <ul v-if="resolvedFeatures.length" class="mobile-menu-list">
          <li v-for="f in resolvedFeatures" :key="f.key">
            <RouterLink
              :to="f.to"
              class="mobile-menu-link"
              :class="{ active: isActive(f) }"
              :aria-label="f.description ? `${f.label}: ${f.description}` : f.label"
              @click="closeMenu"
            >
              <span class="mobile-link-text">
                <span class="mobile-link-title">{{ f.label }}</span>
                <span v-if="f.description" class="mobile-link-desc">{{ f.description }}</span>
              </span>
              <span class="mobile-arrow" aria-hidden="true">→</span>
            </RouterLink>
          </li>
        </ul>

        <template v-if="menuLinks.length">
          <p class="mobile-section-label">On this page</p>
          <ul class="mobile-menu-list">
            <li v-for="link in menuLinks" :key="link.href">
              <a
                :href="link.href"
                class="mobile-menu-link"
                @click="closeMenu"
              >
                <span>{{ link.label }}</span>
                <span class="mobile-arrow" aria-hidden="true">→</span>
              </a>
            </li>
          </ul>
        </template>
      </div>
    </Transition>
  </nav>

  <Transition name="fade-bg">
    <div
      v-if="menuOpen"
      class="mobile-backdrop"
      aria-hidden="true"
      @click="closeMenu"
    ></div>
  </Transition>

  <ShortlistDrawer
    :open="drawerOpen"
    :names="shortlistNames"
    @close="drawerOpen = false"
  />
</template>

<script setup>
import { computed, nextTick, ref } from 'vue';
import { RouterLink, useRoute } from 'vue-router';
import { useFeatures } from '../composables/useFeatures';
import { useShortlist } from '../composables/useShortlist';
import { useAreaStore } from '../stores/area';
import ShortlistDrawer from './ShortlistDrawer.vue';

const props = defineProps({
  ariaLabel:  { type: String, default: 'Site navigation' },
  logoWidth:  { type: Number, default: 180 },
  logoHeight: { type: Number, default: 54 },
  // Anchor or external links specific to the current page (e.g. home
  // page jumps to "How it works"). Mobile-only.
  menuLinks:  { type: Array,  default: () => [] },
  // Override the default features list. SA2-contextual pages can
  // pass `useFeatures(sa2Code)` to keep links pointing at the area.
  features:   { type: Array,  default: null },
  // Opt-out for pages that genuinely shouldn't show feature nav.
  hideFeatures: { type: Boolean, default: false },
});

const route     = useRoute();
const shortlist = useShortlist();
const areaStore = useAreaStore();
const drawerOpen = ref(false);

// Best-effort label lookup. The currently-viewed area's name is always
// known via the store; everything else just shows the code.
const shortlistNames = computed(() => {
  const out = {};
  const a = areaStore.currentArea;
  if (a?.sa2_code && a?.sa2_name) out[a.sa2_code] = a.sa2_name;
  return out;
});

const resolvedFeatures = computed(() =>
  Array.isArray(props.features) && props.features.length
    ? props.features
    : useFeatures()
);

const hasMobileMenu = computed(() =>
  resolvedFeatures.value.length > 0 || props.menuLinks.length > 0
);

const menuOpen     = ref(false);
const hamburgerBtn = ref(null);
const menuDropdown = ref(null);

function toggleMenu() {
  menuOpen.value ? closeMenu() : openMenu();
}

async function openMenu() {
  menuOpen.value = true;
  await nextTick();
  const first = menuDropdown.value?.querySelector('a');
  first?.focus();
}

function closeMenu() {
  menuOpen.value = false;
  hamburgerBtn.value?.focus();
}

// A feature is "active" when its target route name matches the
// current route. We don't compare params because the SA2-contextual
// links shouldn't be reset just because the user is browsing a
// different SA2 in the same feature.
function isActive(feature) {
  return route.name === feature.to.name;
}
</script>

<style scoped>
/* ── Skip link ────────────────────────────────────────────────────────────── */
.skip-link {
  position: absolute;
  top: -100px;
  left: 16px;
  z-index: 999;
  background: #181410;
  color: #fff;
  font-family: 'Source Sans 3', system-ui, sans-serif;
  font-size: 0.9rem;
  font-weight: 600;
  padding: 10px 18px;
  border-radius: 0 0 6px 6px;
  text-decoration: none;
  transition: top 0.15s;
}
.skip-link:focus { top: 0; outline: 2px solid #BE3B1C; outline-offset: 2px; }

/* ── Navbar ───────────────────────────────────────────────────────────────── */
.navbar {
  background: #FFFFFF;
  border-top: 3px solid #BE3B1C;
  border-bottom: 2px solid #181410;
  padding: 0 24px;
  min-height: 72px;
  display: flex;
  align-items: center;
  justify-content: space-between;
  position: sticky;
  top: 0;
  z-index: 100;
  gap: 10px;
  flex-wrap: wrap;
}

.nav-left {
  display: flex;
  align-items: center;
  gap: 16px;
  min-width: 0;
  flex: 1;
}

.nav-right {
  display: flex;
  align-items: center;
  gap: 8px;
  flex-shrink: 0;
}

/* ── Logo ─────────────────────────────────────────────────────────────────── */
.nav-logo-link {
  display: flex;
  align-items: center;
  text-decoration: none;
  min-height: 44px;
  flex-shrink: 0;
}
.nav-logo-link:focus-visible {
  outline: 2px solid #BE3B1C;
  outline-offset: 3px;
  border-radius: 4px;
}
.nav-logo-img {
  height: 48px;
  width: auto;
  display: block;
  object-fit: contain;
  mix-blend-mode: multiply;
}

/* ── Shortlist trigger ────────────────────────────────────────────────────── */
.shortlist-trigger {
  display: inline-flex;
  align-items: center;
  gap: 6px;
  font-family: 'Source Sans 3', system-ui, sans-serif;
  font-size: 0.88rem;
  font-weight: 700;
  color: #181410;
  background: #FFFFFF;
  border: 1px solid #181410;
  border-radius: 4px;
  padding: 8px 12px;
  min-height: 44px;
  cursor: pointer;
  transition: background 0.14s, color 0.14s, border-color 0.14s;
}
.shortlist-trigger:hover {
  background: #181410;
  color: #FFFFFF;
}
.shortlist-trigger.has-items {
  background: #BE3B1C;
  color: #FFFFFF;
  border-color: #BE3B1C;
}
.shortlist-trigger.has-items:hover {
  background: #98300F;
  border-color: #98300F;
}
.shortlist-trigger:focus-visible {
  outline: 3px solid #BE3B1C;
  outline-offset: 2px;
}
.trigger-icon {
  font-size: 1rem;
  line-height: 1;
  display: inline-flex;
  align-items: center;
}
.trigger-label {
  letter-spacing: 0.02em;
}
.trigger-badge {
  display: inline-flex;
  align-items: center;
  justify-content: center;
  background: rgba(255,255,255,0.25);
  color: inherit;
  border-radius: 999px;
  min-width: 22px;
  height: 22px;
  padding: 0 6px;
  font-size: 0.78rem;
  font-weight: 700;
  font-variant-numeric: tabular-nums;
}

@media (max-width: 640px) {
  .trigger-label { display: none; }
  .shortlist-trigger { padding: 8px 10px; }
}

/* ── Features nav (desktop) ───────────────────────────────────────────────── */
.features-nav {
  display: flex;
  align-items: center;
  list-style: none;
  margin: 0;
  padding: 0;
  gap: 0;
  border: 1.5px solid #181410;
  border-radius: 6px;
  overflow: hidden;
}
.features-nav li {
  display: flex;
  align-items: stretch;
}
/* Divider between tabs */
.features-nav li + li {
  border-left: 1.5px solid #181410;
}
.feature-link {
  display: inline-flex;
  align-items: center;
  justify-content: center;
  text-decoration: none;
  font-family: 'Source Sans 3', system-ui, sans-serif;
  font-size: 0.82rem;
  font-weight: 700;
  color: #181410;
  padding: 0 13px;
  min-height: 44px;
  white-space: nowrap;
  letter-spacing: 0.01em;
  background: #FFFFFF;
  transition: background 0.14s, color 0.14s;
}
.feature-link:hover {
  background: #F2EDE7;
  color: #BE3B1C;
}
.feature-link.active {
  background: #181410;
  color: #FFFFFF;
}
.feature-link:focus-visible {
  outline: 3px solid #BE3B1C;
  outline-offset: 2px;
  z-index: 1;
  position: relative;
}

/* ── Hamburger button ─────────────────────────────────────────────────────── */
.hamburger {
  display: none;
  flex-direction: column;
  justify-content: center;
  align-items: center;
  gap: 6px;
  width: 48px;
  height: 48px;
  background: none;
  border: 1px solid #E0DAD4;
  cursor: pointer;
  padding: 0;
  flex-shrink: 0;
  border-radius: 6px;
  transition: background 0.15s, border-color 0.15s;
}
.hamburger:hover { background: #F2EDE7; border-color: #BE3B1C; }
.hamburger:focus-visible { outline: 3px solid #BE3B1C; outline-offset: 2px; }

.bar {
  display: block;
  width: 22px;
  height: 2px;
  background: #181410;
  border-radius: 2px;
  transition: transform 0.22s ease, opacity 0.22s ease;
  transform-origin: center;
}
.hamburger.open .bar-1 { transform: translateY(8px) rotate(45deg); }
.hamburger.open .bar-2 { opacity: 0; transform: scaleX(0); }
.hamburger.open .bar-3 { transform: translateY(-8px) rotate(-45deg); }

/* ── Mobile dropdown ──────────────────────────────────────────────────────── */
.mobile-menu {
  display: none;
  position: absolute;
  top: calc(100% + 2px);
  left: 0;
  right: 0;
  background: #FFFFFF;
  border-bottom: 2px solid #181410;
  box-shadow: 0 8px 24px rgba(24,20,16,0.12);
  z-index: 99;
  padding: 8px 0 4px;
}

.mobile-section-label {
  font-size: 0.72rem;
  text-transform: uppercase;
  letter-spacing: 0.08em;
  font-weight: 700;
  color: #706B67;
  margin: 8px 24px 4px;
}

.mobile-menu-list {
  list-style: none;
  padding: 0 0 6px;
  margin: 0;
}

.mobile-menu-link {
  display: flex;
  align-items: center;
  justify-content: space-between;
  padding: 14px 24px;
  font-family: 'Source Sans 3', system-ui, sans-serif;
  font-size: 1rem;
  font-weight: 600;
  color: #181410;
  text-decoration: none;
  min-height: 52px;
  border-bottom: 1px solid #F2EDE7;
  transition: background 0.12s, color 0.12s, padding-left 0.12s;
}
.mobile-menu-list li:last-child .mobile-menu-link { border-bottom: none; }
.mobile-menu-link:hover {
  background: #F2EDE7;
  color: #BE3B1C;
  padding-left: 30px;
}
.mobile-menu-link.active {
  background: #181410;
  color: #FFFFFF;
}
.mobile-menu-link.active .mobile-arrow { color: #FFFFFF; }
.mobile-menu-link:focus-visible {
  outline: 3px solid #BE3B1C;
  outline-offset: -3px;
  background: #F2EDE7;
}
.mobile-arrow {
  color: #706B67;
  font-size: 0.9rem;
}

.mobile-link-text {
  display: flex;
  flex-direction: column;
  gap: 2px;
  min-width: 0;
}
.mobile-link-title {
  font-weight: 700;
}
.mobile-link-desc {
  font-size: 0.82rem;
  font-weight: 400;
  color: #706B67;
  line-height: 1.4;
}
.mobile-menu-link.active .mobile-link-desc {
  color: rgba(255,255,255,0.7);
}

/* ── Backdrop ─────────────────────────────────────────────────────────────── */
.mobile-backdrop {
  display: none;
  position: fixed;
  inset: 0;
  background: rgba(24,20,16,0.35);
  z-index: 50;
}

.menu-drop-enter-active { transition: opacity 0.18s ease, transform 0.18s ease; }
.menu-drop-leave-active { transition: opacity 0.14s ease, transform 0.14s ease; }
.menu-drop-enter-from   { opacity: 0; transform: translateY(-8px); }
.menu-drop-leave-to     { opacity: 0; transform: translateY(-8px); }

.fade-bg-enter-active   { transition: opacity 0.18s ease; }
.fade-bg-leave-active   { transition: opacity 0.14s ease; }
.fade-bg-enter-from     { opacity: 0; }
.fade-bg-leave-to       { opacity: 0; }

/* ── Responsive ───────────────────────────────────────────────────────────── */
/* Two-word labels need more horizontal room than the old one-word
   row, so the hamburger threshold sits higher. Below this width the
   feature buttons would wrap onto a second line. */
@media (max-width: 1080px) {
  .features-nav { display: none; }
  .hamburger    { display: flex; }
  .mobile-menu, .mobile-backdrop { display: block; }
}

@media (max-width: 640px) {
  .navbar       { padding: 0 16px; min-height: 64px; }
  .nav-logo-img { height: 40px; }
}

@media (max-width: 400px) {
  .navbar       { padding: 0 14px; }
  .nav-logo-img { height: 36px; }
}

@media (prefers-reduced-motion: reduce) {
  .bar,
  .skip-link,
  .hamburger,
  .feature-link,
  .mobile-menu-link  { transition: none; }
  .menu-drop-enter-active,
  .menu-drop-leave-active,
  .fade-bg-enter-active,
  .fade-bg-leave-active   { transition: none; }
}
</style>
