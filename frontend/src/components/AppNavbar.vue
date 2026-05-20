<template>
  <a href="#main-content" class="skip-link">Skip to main content</a>

  <nav
    ref="navEl"
    class="navbar"
    :class="{ 'navbar-scrolled': scrolled }"
    :aria-label="ariaLabel"
  >
    <!-- LEFT: logo + optional back button -->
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

    <!-- CENTRE: primary navigation (desktop) -->
    <nav class="primary-nav" aria-label="Primary navigation">
      <RouterLink to="/" class="pnav-link" :class="{ active: route.name === 'home' }" :aria-current="route.name === 'home' ? 'page' : null">Home</RouterLink>
      <RouterLink :to="{ name: 'map' }" class="pnav-link" :class="{ active: route.name === 'map' }" :aria-current="route.name === 'map' ? 'page' : null">Explore</RouterLink>
      <RouterLink :to="{ name: 'compare' }" class="pnav-link" :class="{ active: route.name === 'compare' }" :aria-current="route.name === 'compare' ? 'page' : null">Compare</RouterLink>

      <!-- Tools: opens on CSS hover; JS click for keyboard users -->
      <div class="mega-wrap" :class="{ 'is-open': megaOpen }">
        <button
          ref="megaBtn"
          type="button"
          class="pnav-link pnav-tools"
          :class="{ active: toolsActive }"
          :aria-expanded="String(megaOpen)"
          aria-haspopup="true"
          aria-controls="mega-panel"
          @click="toggleMega"
          @keydown.escape.stop="closeMega"
          @keydown.down.prevent="focusMegaFirst"
        >
          Tools
          <svg class="chevron" width="10" height="6" viewBox="0 0 10 6" aria-hidden="true" fill="none">
            <path d="M1 1l4 4 4-4" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round"/>
          </svg>
        </button>

        <!-- Panel: always in DOM, CSS visibility controls show/hide.
             Hover is handled by .mega-wrap:hover CSS rule so there are
             no JS timers and no race conditions. JS only adds .is-open
             for click/keyboard access. -->
        <div
          id="mega-panel"
          ref="megaPanel"
          class="mega-panel"
          role="region"
          aria-label="Tools menu"
          @keydown.escape.stop="closeMega"
        >
          <div v-for="group in toolGroups" :key="group.label" class="mega-group">
            <p class="mega-group-label">{{ group.label }}</p>
            <RouterLink
              v-for="tool in group.tools"
              :key="tool.key"
              :to="tool.to"
              class="mega-tool"
              :class="{ active: isActive(tool) }"
              @click="closeMega"
            >
              <span
                class="tool-icon"
                aria-hidden="true"
                v-html="tool.icon"
                :style="!isActive(tool) ? { background: tool.light, borderColor: tool.accent + '55', color: tool.accent } : {}"
              ></span>
              <span class="tool-text">
                <span class="tool-label">{{ tool.label }}</span>
                <span class="tool-desc">{{ tool.description }}</span>
              </span>
            </RouterLink>
          </div>
        </div>
      </div>
    </nav>

    <!-- RIGHT: shortlist + help + hamburger -->
    <div class="nav-right">
      <slot name="right" />

      <button
        type="button"
        class="shortlist-trigger"
        :class="{ 'has-items': shortlist.count.value > 0 }"
        :aria-label="`Saved areas (${shortlist.count.value} of ${shortlist.MAX_CODES})`"
        @click="drawerOpen = true"
      >
        <span class="trigger-icon" aria-hidden="true">⇆</span>
        <span class="trigger-label">
          {{ shortlist.count.value > 0 ? `Saved ${shortlist.count.value}` : 'Saved' }}
        </span>
        <span v-if="shortlist.count.value > 0" class="trigger-badge" aria-hidden="true">
          {{ shortlist.count.value }}
        </span>
      </button>

      <!-- Help ? button: click-only dropdown for glossary and site guides -->
      <div class="help-wrap" :class="{ 'help-open': helpOpen }">
        <button
          ref="helpBtn"
          type="button"
          class="help-trigger"
          :aria-expanded="String(helpOpen)"
          aria-controls="help-panel"
          aria-label="Help and glossary"
          @click="toggleHelp"
          @keydown.escape.stop="closeHelp"
        >?</button>

        <div
          id="help-panel"
          ref="helpPanel"
          class="help-panel"
          role="menu"
          aria-label="Help links"
          @keydown.escape.stop="closeHelp"
        >
          <RouterLink
            v-for="link in helpLinks"
            :key="link.key"
            :to="link.to"
            class="help-item"
            role="menuitem"
            @click="closeHelp"
          >
            <span class="help-item-icon" aria-hidden="true">{{ link.icon }}</span>
            <span class="help-item-text">
              <span class="help-item-label">{{ link.label }}</span>
              <span class="help-item-desc">{{ link.description }}</span>
            </span>
          </RouterLink>
        </div>
      </div>

      <!-- Hamburger: mobile only -->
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

    <!-- Mobile drawer -->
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
        <ul class="mobile-primary-list">
          <li><RouterLink to="/" class="mobile-primary-link" @click="closeMenu">Home</RouterLink></li>
          <li><RouterLink :to="{ name: 'map' }" class="mobile-primary-link" @click="closeMenu">Explore the map</RouterLink></li>
          <li><RouterLink :to="{ name: 'compare' }" class="mobile-primary-link" @click="closeMenu">Compare areas</RouterLink></li>
        </ul>

        <div v-for="group in toolGroups" :key="group.label" class="mobile-group">
          <p class="mobile-group-label">{{ group.label }}</p>
          <ul class="mobile-menu-list">
            <li v-for="tool in group.tools" :key="tool.key">
              <RouterLink :to="tool.to" class="mobile-menu-link" :class="{ active: isActive(tool) }" @click="closeMenu">
                <span
                  class="mobile-tool-icon"
                  aria-hidden="true"
                  v-html="tool.icon"
                  :style="!isActive(tool) ? { background: tool.light, borderColor: tool.accent + '55', color: tool.accent } : {}"
                ></span>
                <span class="mobile-link-text">
                  <span class="mobile-link-title">{{ tool.label }}</span>
                  <span class="mobile-link-desc">{{ tool.description }}</span>
                </span>
                <span class="mobile-arrow" aria-hidden="true">→</span>
              </RouterLink>
            </li>
          </ul>
        </div>

        <div class="mobile-group">
          <p class="mobile-group-label">Help</p>
          <ul class="mobile-menu-list">
            <li v-for="link in helpLinks" :key="link.key">
              <RouterLink :to="link.to" class="mobile-menu-link" @click="closeMenu">
                <span class="mobile-link-text">
                  <span class="mobile-link-title">{{ link.label }}</span>
                  <span class="mobile-link-desc">{{ link.description }}</span>
                </span>
                <span class="mobile-arrow" aria-hidden="true">→</span>
              </RouterLink>
            </li>
          </ul>
        </div>

        <template v-if="menuLinks.length">
          <p class="mobile-group-label">On this page</p>
          <ul class="mobile-menu-list">
            <li v-for="link in menuLinks" :key="link.href">
              <a :href="link.href" class="mobile-menu-link" @click="closeMenu">
                <span>{{ link.label }}</span>
                <span class="mobile-arrow" aria-hidden="true">→</span>
              </a>
            </li>
          </ul>
        </template>
      </div>
    </Transition>
  </nav>

  <!-- Mobile backdrop -->
  <Transition name="fade-bg">
    <div v-if="menuOpen" class="mobile-backdrop" aria-hidden="true" @click="closeMenu"></div>
  </Transition>

  <ShortlistDrawer :open="drawerOpen" :names="shortlistNames" @close="drawerOpen = false" />
</template>

<script setup>
import { computed, nextTick, onMounted, onUnmounted, ref } from 'vue';
import { RouterLink, useRoute, useRouter } from 'vue-router';
import { useFeatures } from '../composables/useFeatures';
import { useShortlist } from '../composables/useShortlist';
import { useAreaStore } from '../stores/area';
import ShortlistDrawer from './ShortlistDrawer.vue';

const props = defineProps({
  ariaLabel:    { type: String,  default: 'Site navigation' },
  logoWidth:    { type: Number,  default: 180 },
  logoHeight:   { type: Number,  default: 54 },
  menuLinks:    { type: Array,   default: () => [] },
  features:     { type: Array,   default: null },
  hideFeatures: { type: Boolean, default: false },
});

const route     = useRoute();
const router    = useRouter();
const shortlist = useShortlist();
const areaStore = useAreaStore();

const drawerOpen   = ref(false);
const menuOpen     = ref(false);
const megaOpen     = ref(false);  // click-toggle for keyboard access
const helpOpen     = ref(false);
const scrolled     = ref(false);

const navEl        = ref(null);
const megaBtn      = ref(null);
const megaPanel    = ref(null);
const helpBtn      = ref(null);
const helpPanel    = ref(null);
const hamburgerBtn = ref(null);
const menuDropdown = ref(null);

// --- Shortlist ---
const shortlistNames = computed(() => {
  const out = {};
  const a = areaStore.currentArea;
  if (a?.sa2_code && a?.sa2_name) out[a.sa2_code] = a.sa2_name;
  return out;
});

// --- Features ---
const resolvedFeatures = computed(() =>
  Array.isArray(props.features) && props.features.length
    ? props.features
    : useFeatures()
);

const CATEGORY_ORDER = [
  { key: 'money',     label: 'Money' },
  { key: 'health',    label: 'Health' },
  { key: 'community', label: 'Community' },
];

const helpLinks = [
  { key: 'glossary',     label: 'Glossary',      description: 'Plain-language definitions for every term on the site.',   icon: '≡', to: { name: 'glossary' } },
  { key: 'how-it-works', label: 'How it works',  description: 'A quick guide to the six tools and how to use them.',      icon: '?', to: { name: 'home', hash: '#how-it-works' } },
  { key: 'about-data',   label: 'About the data',description: 'Where the rent, health, community and safety data comes from.', icon: 'i', to: { name: 'home', hash: '#about-data' } },
];

const toolGroups = computed(() => {
  const feats = resolvedFeatures.value;
  return CATEGORY_ORDER
    .map(cat => ({ label: cat.label, tools: feats.filter(f => f.category === cat.key) }))
    .filter(g => g.tools.length > 0);
});

const toolKeys    = computed(() => resolvedFeatures.value.map(f => f.to.name));
const toolsActive = computed(() => toolKeys.value.includes(route.name));

function isActive(feature) { return route.name === feature.to.name; }

const hasMobileMenu = computed(() => !props.hideFeatures || props.menuLinks.length > 0);

// --- Mega-menu (click/keyboard toggle; hover handled by CSS) ---
function closeMega() {
  megaOpen.value = false;
  megaBtn.value?.focus();
}
function toggleMega() {
  if (megaOpen.value) { closeMega(); }
  else { megaOpen.value = true; }
}
async function focusMegaFirst() {
  megaOpen.value = true;
  await nextTick();
  megaPanel.value?.querySelector('a')?.focus();
}

// --- Help dropdown ---
function closeHelp() {
  helpOpen.value = false;
  helpBtn.value?.focus();
}
function toggleHelp() {
  if (helpOpen.value) { closeHelp(); }
  else { helpOpen.value = true; }
}

// Outside-click: close mega or help when clicking outside the navbar.
function onDocClick(e) {
  if (!navEl.value?.contains(e.target)) {
    megaOpen.value = false;
    helpOpen.value = false;
  }
}

// Close on route change.
const unsubRouter = router.afterEach(() => {
  megaOpen.value = false;
  helpOpen.value = false;
  menuOpen.value = false;
});

// --- Mobile menu ---
function toggleMenu() { menuOpen.value ? closeMenu() : openMenu(); }
async function openMenu() {
  menuOpen.value = true;
  await nextTick();
  menuDropdown.value?.querySelector('a, button')?.focus();
}
function closeMenu() {
  menuOpen.value = false;
  hamburgerBtn.value?.focus();
}

// --- Scroll elevation ---
function onScroll() { scrolled.value = window.scrollY > 8; }

onMounted(() => {
  window.addEventListener('scroll', onScroll, { passive: true });
  document.addEventListener('click', onDocClick, { capture: true });
});
onUnmounted(() => {
  window.removeEventListener('scroll', onScroll);
  document.removeEventListener('click', onDocClick, { capture: true });
  unsubRouter();
});
</script>

<style scoped>
/* ── Skip link ─────────────────────────────────────────────────────────────── */
.skip-link {
  position: absolute; top: -100px; left: 16px; z-index: 999;
  background: #181410; color: #fff;
  font-family: 'Source Sans 3', system-ui, sans-serif;
  font-size: 0.9rem; font-weight: 600;
  padding: 10px 18px; border-radius: 0 0 6px 6px;
  text-decoration: none; transition: top 0.15s;
}
.skip-link:focus { top: 0; outline: 2px solid #BE3B1C; outline-offset: 2px; }

/* ── Navbar shell ──────────────────────────────────────────────────────────── */
.navbar {
  background: #FFFFFF;
  border-top: 3px solid #BE3B1C;
  border-bottom: 1px solid #E8E2DC;
  padding: 0 28px;
  min-height: 72px;
  display: grid;
  grid-template-columns: 1fr auto 1fr;
  align-items: center;
  position: sticky;
  top: 0;
  z-index: 100;
  transition: box-shadow 0.2s ease;
}
.navbar-scrolled { box-shadow: 0 2px 16px rgba(24,20,16,0.10); }

/* ── Logo ──────────────────────────────────────────────────────────────────── */
.nav-left { display: flex; align-items: center; gap: 14px; min-width: 0; }
.nav-logo-link {
  display: flex; align-items: center; text-decoration: none;
  min-height: 44px; flex-shrink: 0;
}
.nav-logo-link:focus-visible { outline: 2px solid #BE3B1C; outline-offset: 3px; border-radius: 4px; }
.nav-logo-img { height: 44px; width: auto; display: block; object-fit: contain; mix-blend-mode: multiply; }

/* ── Primary nav ───────────────────────────────────────────────────────────── */
.primary-nav {
  display: flex;
  align-items: center;
  /* No position:relative - mega-panel positions relative to the navbar
     (position:sticky) so left:50% centers on the full viewport width. */
}

.pnav-link {
  display: inline-flex; align-items: center; gap: 5px;
  font-family: 'Source Sans 3', system-ui, sans-serif;
  font-size: 0.88rem; font-weight: 700;
  letter-spacing: 0.03em; text-transform: uppercase;
  color: #3A3330; text-decoration: none;
  padding: 0 16px; min-height: 72px;
  border-bottom: 3px solid transparent;
  border-left: 0; border-right: 0; border-top: 0;
  background: transparent; cursor: pointer;
  transition: color 0.14s, border-color 0.14s;
  white-space: nowrap;
}
.pnav-link:hover { color: #BE3B1C; }
.pnav-link.active { color: #BE3B1C; border-bottom-color: #BE3B1C; }
.pnav-link:focus-visible { outline: 2px solid #BE3B1C; outline-offset: -4px; border-radius: 2px; }

.chevron { flex-shrink: 0; margin-top: 1px; transition: transform 0.18s ease; }
.mega-wrap.is-open .chevron,
.mega-wrap:hover .chevron { transform: rotate(180deg); }

/* ── Mega-menu (CSS hover - no JS timers) ──────────────────────────────────── */
.mega-wrap { position: static; }

.mega-panel {
  /* Position absolute relative to the navbar (nearest positioned ancestor).
     left:50% = center of 100vw-wide navbar = center of viewport. */
  position: absolute;
  top: 100%;
  left: 50%;
  width: min(840px, 96vw);
  background: #FAFAF8;
  border: 1px solid #E0DAD4;
  border-top: none;
  border-radius: 0 0 10px 10px;
  box-shadow: 0 12px 40px rgba(24,20,16,0.14);
  display: grid;
  grid-template-columns: repeat(3, 1fr);
  gap: 0;
  z-index: 200;
  overflow: hidden;
  /* Hidden by default - shown by CSS hover or .is-open class */
  opacity: 0;
  visibility: hidden;
  pointer-events: none;
  transform: translateX(-50%) translateY(-6px);
  transition: opacity 0.16s ease, transform 0.16s ease, visibility 0s linear 0.16s;
}

/* Open via CSS hover: no JS, no timers */
.mega-wrap:hover .mega-panel,
.mega-wrap.is-open .mega-panel {
  opacity: 1;
  visibility: visible;
  pointer-events: auto;
  transform: translateX(-50%) translateY(0);
  transition: opacity 0.16s ease, transform 0.16s ease, visibility 0s linear 0s;
}

.mega-group {
  padding: 18px 18px 20px;
  border-right: 1px solid #E8E2DC;
}
.mega-group:last-child { border-right: 0; }

.mega-group-label {
  font-size: 0.67rem; font-weight: 700;
  text-transform: uppercase; letter-spacing: 0.12em;
  color: #BE3B1C; margin: 0 0 10px;
}

.mega-tool {
  display: flex; align-items: flex-start; gap: 10px;
  padding: 9px 8px; border-radius: 6px;
  text-decoration: none; margin-bottom: 2px;
  transition: background 0.12s;
}
.mega-tool:hover { background: #F0EAE3; }
.mega-tool.active { background: #181410; }
.mega-tool:focus-visible { outline: 2px solid #BE3B1C; outline-offset: 1px; border-radius: 6px; }

.tool-icon {
  width: 30px; height: 30px;
  display: flex; align-items: center; justify-content: center;
  border: 1px solid #E0DAD4; border-radius: 6px;
  flex-shrink: 0; margin-top: 1px;
  /* background/border/color overridden inline per tool */
}
.tool-icon :deep(svg) {
  width: 16px; height: 16px;
  display: block; flex-shrink: 0;
}
.mega-tool.active .tool-icon {
  background: rgba(255,255,255,0.15) !important;
  border-color: rgba(255,255,255,0.25) !important;
  color: #FFFFFF !important;
}

.tool-text { display: flex; flex-direction: column; gap: 2px; min-width: 0; }
.tool-label {
  font-family: 'Source Sans 3', system-ui, sans-serif;
  font-size: 0.88rem; font-weight: 700; color: #181410; line-height: 1.2;
}
.tool-desc {
  font-family: 'Source Sans 3', system-ui, sans-serif;
  font-size: 0.76rem; font-weight: 400; color: #706B67; line-height: 1.4;
}
.mega-tool.active .tool-label { color: #FFFFFF; }
.mega-tool.active .tool-desc  { color: rgba(255,255,255,0.75); }

/* ── Right side ────────────────────────────────────────────────────────────── */
.nav-right {
  display: flex; align-items: center;
  justify-content: flex-end; gap: 8px;
}

/* ── Shortlist trigger ─────────────────────────────────────────────────────── */
.shortlist-trigger {
  display: inline-flex; align-items: center; gap: 6px;
  font-family: 'Source Sans 3', system-ui, sans-serif;
  font-size: 0.82rem; font-weight: 700;
  color: #181410; background: #FFFFFF;
  border: 1.5px solid #D0C8C0; border-radius: 20px;
  padding: 7px 14px; min-height: 38px; cursor: pointer;
  transition: background 0.14s, color 0.14s, border-color 0.14s, box-shadow 0.14s;
}
.shortlist-trigger:hover { border-color: #BE3B1C; color: #BE3B1C; box-shadow: 0 0 0 3px rgba(190,59,28,0.08); }
.shortlist-trigger.has-items { background: #BE3B1C; color: #FFFFFF; border-color: #BE3B1C; }
.shortlist-trigger.has-items:hover { background: #98300F; border-color: #98300F; }
.shortlist-trigger:focus-visible { outline: 2px solid #BE3B1C; outline-offset: 2px; }
.trigger-icon { font-size: 1rem; line-height: 1; }
.trigger-label { letter-spacing: 0.01em; }
.trigger-badge {
  display: inline-flex; align-items: center; justify-content: center;
  background: rgba(255,255,255,0.25); color: inherit;
  border-radius: 999px; min-width: 20px; height: 20px;
  padding: 0 5px; font-size: 0.75rem; font-weight: 700;
  font-variant-numeric: tabular-nums;
}

/* ── Help button + dropdown ────────────────────────────────────────────────── */
.help-wrap { position: relative; }

.help-trigger {
  display: inline-flex; align-items: center; justify-content: center;
  width: 34px; height: 34px;
  font-family: 'Source Sans 3', system-ui, sans-serif;
  font-size: 0.95rem; font-weight: 700;
  color: #706B67; background: #FFFFFF;
  border: 1.5px solid #D0C8C0; border-radius: 50%;
  cursor: pointer;
  transition: border-color 0.14s, color 0.14s, background 0.14s;
}
.help-trigger:hover, .help-open .help-trigger {
  border-color: #BE3B1C; color: #BE3B1C;
  background: #FFF6F4;
}
.help-trigger:focus-visible { outline: 2px solid #BE3B1C; outline-offset: 2px; }

.help-panel {
  position: absolute;
  top: calc(100% + 8px);
  right: 0;
  width: 280px;
  background: #FAFAF8;
  border: 1px solid #E0DAD4;
  border-radius: 8px;
  box-shadow: 0 8px 28px rgba(24,20,16,0.14);
  padding: 6px;
  z-index: 200;
  opacity: 0;
  visibility: hidden;
  pointer-events: none;
  transform: translateY(-4px);
  transition: opacity 0.15s ease, transform 0.15s ease, visibility 0s linear 0.15s;
}
.help-open .help-panel {
  opacity: 1;
  visibility: visible;
  pointer-events: auto;
  transform: translateY(0);
  transition: opacity 0.15s ease, transform 0.15s ease, visibility 0s linear 0s;
}

.help-item {
  display: flex; align-items: flex-start; gap: 10px;
  padding: 10px 10px; border-radius: 6px;
  text-decoration: none;
  transition: background 0.12s;
}
.help-item:hover { background: #F0EAE3; }
.help-item:focus-visible { outline: 2px solid #BE3B1C; outline-offset: 1px; border-radius: 6px; }

.help-item-icon {
  display: inline-flex; align-items: center; justify-content: center;
  width: 22px; height: 22px; flex-shrink: 0;
  background: #FFFFFF; border: 1px solid #E0DAD4; border-radius: 4px;
  font-family: 'Source Sans 3', system-ui, sans-serif;
  font-size: 0.85rem; font-weight: 700; color: #706B67;
  margin-top: 1px;
}
.help-item-text { display: flex; flex-direction: column; gap: 2px; }
.help-item-label { font-family: 'Source Sans 3', system-ui, sans-serif; font-size: 0.88rem; font-weight: 700; color: #181410; }
.help-item-desc  { font-family: 'Source Sans 3', system-ui, sans-serif; font-size: 0.74rem; font-weight: 400; color: #706B67; line-height: 1.4; }

/* ── Hamburger ─────────────────────────────────────────────────────────────── */
.hamburger {
  display: none; flex-direction: column; justify-content: center;
  align-items: center; gap: 6px; width: 48px; height: 48px;
  background: none; border: 1px solid #E0DAD4; cursor: pointer;
  padding: 0; flex-shrink: 0; border-radius: 6px;
  transition: background 0.15s, border-color 0.15s;
}
.hamburger:hover { background: #F2EDE7; border-color: #BE3B1C; }
.hamburger:focus-visible { outline: 2px solid #BE3B1C; outline-offset: 2px; }
.bar {
  display: block; width: 22px; height: 2px;
  background: #181410; border-radius: 2px;
  transition: transform 0.22s ease, opacity 0.22s ease; transform-origin: center;
}
.hamburger.open .bar-1 { transform: translateY(8px) rotate(45deg); }
.hamburger.open .bar-2 { opacity: 0; transform: scaleX(0); }
.hamburger.open .bar-3 { transform: translateY(-8px) rotate(-45deg); }

/* ── Mobile menu ───────────────────────────────────────────────────────────── */
.mobile-menu {
  display: none; position: absolute;
  top: calc(100% + 1px); left: 0; right: 0;
  background: #FFFFFF; border-bottom: 2px solid #181410;
  box-shadow: 0 8px 24px rgba(24,20,16,0.12);
  z-index: 99; padding-bottom: 8px;
  max-height: 85vh; overflow-y: auto; -webkit-overflow-scrolling: touch;
}
.mobile-primary-list { list-style: none; margin: 0; padding: 6px 0 0; border-bottom: 2px solid #E8E2DC; }
.mobile-primary-link {
  display: block; padding: 15px 24px;
  font-family: 'Source Sans 3', system-ui, sans-serif;
  font-size: 1.05rem; font-weight: 700; color: #181410;
  text-decoration: none; letter-spacing: 0.01em;
}
.mobile-primary-link:hover { color: #BE3B1C; }
.mobile-primary-link:focus-visible { outline: 2px solid #BE3B1C; outline-offset: -2px; }
.mobile-group { padding-top: 4px; }
.mobile-group-label {
  font-size: 0.7rem; text-transform: uppercase; letter-spacing: 0.1em;
  font-weight: 700; color: #BE3B1C; margin: 10px 24px 2px;
}
.mobile-menu-list { list-style: none; padding: 0 0 6px; margin: 0; }
.mobile-menu-link {
  display: flex; align-items: center; gap: 12px; justify-content: space-between;
  padding: 13px 24px;
  font-family: 'Source Sans 3', system-ui, sans-serif;
  font-size: 0.95rem; font-weight: 600; color: #181410;
  text-decoration: none; min-height: 52px;
  border-bottom: 1px solid #F2EDE7;
  transition: background 0.12s, color 0.12s, padding-left 0.12s;
}
.mobile-menu-list li:last-child .mobile-menu-link { border-bottom: none; }
.mobile-menu-link:hover { background: #F2EDE7; color: #BE3B1C; padding-left: 30px; }
.mobile-menu-link.active { background: #181410; color: #FFFFFF; }
.mobile-menu-link.active .mobile-arrow { color: #FFFFFF; }
.mobile-menu-link:focus-visible { outline: 2px solid #BE3B1C; outline-offset: -2px; background: #F2EDE7; }
.mobile-arrow { color: #706B67; font-size: 0.9rem; flex-shrink: 0; margin-left: auto; }
.mobile-link-text { display: flex; flex-direction: column; gap: 2px; min-width: 0; flex: 1; }
.mobile-link-title { font-weight: 700; }
.mobile-link-desc { font-size: 0.79rem; font-weight: 400; color: #706B67; line-height: 1.4; }
.mobile-menu-link.active .mobile-link-desc { color: rgba(255,255,255,0.7); }
.mobile-tool-icon {
  width: 32px; height: 32px; flex-shrink: 0;
  display: flex; align-items: center; justify-content: center;
  border: 1px solid #E0DAD4; border-radius: 7px;
}
.mobile-tool-icon :deep(svg) { width: 17px; height: 17px; display: block; }
.mobile-menu-link.active .mobile-tool-icon {
  background: rgba(255,255,255,0.15) !important;
  border-color: rgba(255,255,255,0.25) !important;
  color: #FFFFFF !important;
}

/* ── Backdrop ──────────────────────────────────────────────────────────────── */
.mobile-backdrop {
  display: none; position: fixed; inset: 0;
  background: rgba(24,20,16,0.35); z-index: 50;
}
.menu-drop-enter-active { transition: opacity 0.18s ease, transform 0.18s ease; }
.menu-drop-leave-active { transition: opacity 0.14s ease, transform 0.14s ease; }
.menu-drop-enter-from   { opacity: 0; transform: translateY(-8px); }
.menu-drop-leave-to     { opacity: 0; transform: translateY(-8px); }
.fade-bg-enter-active { transition: opacity 0.18s ease; }
.fade-bg-leave-active { transition: opacity 0.14s ease; }
.fade-bg-enter-from   { opacity: 0; }
.fade-bg-leave-to     { opacity: 0; }

/* ── Responsive ────────────────────────────────────────────────────────────── */
@media (max-width: 900px) {
  .primary-nav { display: none; }
  .hamburger   { display: flex; }
  .mobile-menu, .mobile-backdrop { display: block; }
  .navbar { grid-template-columns: 1fr auto; }
}
@media (max-width: 640px) {
  .navbar { padding: 0 16px; min-height: 60px; }
  .nav-logo-img { height: 38px; }
  .trigger-label { display: none; }
  .shortlist-trigger { padding: 7px 10px; }
}
@media (max-width: 400px) {
  .navbar { padding: 0 12px; }
  .nav-logo-img { height: 34px; }
}
@media (prefers-reduced-motion: reduce) {
  .bar, .skip-link, .hamburger, .pnav-link,
  .mobile-menu-link, .mega-tool, .shortlist-trigger,
  .help-trigger { transition: none; }
  .mega-panel, .help-panel { transition: none; }
  .menu-drop-enter-active, .menu-drop-leave-active,
  .fade-bg-enter-active,   .fade-bg-leave-active { transition: none; }
  .chevron { transition: none; }
}
</style>
