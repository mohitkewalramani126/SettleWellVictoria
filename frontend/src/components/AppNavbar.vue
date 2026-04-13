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
      <!-- Desktop slot content (hidden on mobile when hamburger is present) -->
      <div
        class="slot-right"
        :class="{ 'slot-right--collapsible': menuLinks.length > 0 }"
      >
        <slot name="right" />
      </div>

      <!-- Hamburger button - only renders when menuLinks are provided -->
      <button
        v-if="menuLinks.length > 0"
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

    <!-- Mobile dropdown - inside nav so it inherits sticky position -->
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
        <ul class="mobile-menu-list">
          <li v-for="link in menuLinks" :key="link.href">
            <a
              :href="link.href"
              class="mobile-menu-link"
              @click="closeMenu"
            >{{ link.label }}</a>
          </li>
        </ul>
      </div>
    </Transition>
  </nav>

  <!-- Backdrop - covers page when menu is open -->
  <Transition name="fade-bg">
    <div
      v-if="menuOpen"
      class="mobile-backdrop"
      aria-hidden="true"
      @click="closeMenu"
    ></div>
  </Transition>
</template>

<script setup>
import { ref, nextTick } from 'vue';
import { RouterLink } from 'vue-router';

const props = defineProps({
  ariaLabel:  { type: String, default: 'Site navigation' },
  logoWidth:  { type: Number, default: 180 },
  logoHeight: { type: Number, default: 54 },
  // Array of { label: string, href: string } - drives the mobile hamburger menu
  menuLinks:  { type: Array, default: () => [] },
});

const menuOpen     = ref(false);
const hamburgerBtn = ref(null);
const menuDropdown = ref(null);

function toggleMenu() {
  menuOpen.value ? closeMenu() : openMenu();
}

async function openMenu() {
  menuOpen.value = true;
  await nextTick();
  // Focus first link when menu opens
  const first = menuDropdown.value?.querySelector('a');
  first?.focus();
}

function closeMenu() {
  menuOpen.value = false;
  // Return focus to the hamburger button
  hamburgerBtn.value?.focus();
}
</script>

<style scoped>
/* ── Skip link ────────────────────────────────────────────────────────────── */
/* Visually hidden until focused - standard skip-nav pattern */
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

.skip-link:focus {
  top: 0;
  outline: 2px solid #BE3B1C;
  outline-offset: 2px;
}

/* ── Navbar ───────────────────────────────────────────────────────────────── */
.navbar {
  background: #FFFFFF;
  border-top: 3px solid #BE3B1C;
  border-bottom: 2px solid #181410;
  padding: 0 32px;
  height: 72px;
  display: flex;
  align-items: center;
  justify-content: space-between;
  position: sticky;
  top: 0;
  z-index: 100;
  gap: 12px;
  /* No overflow: hidden - the mobile dropdown is absolutely positioned inside */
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
  gap: 12px;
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

/* ── Desktop slot (hidden on mobile when hamburger is present) ────────────── */
.slot-right--collapsible {
  display: flex;
  align-items: center;
}

/* ── Hamburger button ─────────────────────────────────────────────────────── */
/* Hidden on desktop, shown on mobile */
.hamburger {
  display: none;
  flex-direction: column;
  justify-content: center;
  align-items: center;
  gap: 6px;
  width: 44px;
  height: 44px;
  background: none;
  border: none;
  cursor: pointer;
  padding: 0;
  flex-shrink: 0;
  border-radius: 4px;
  transition: background 0.15s;
}

.hamburger:hover        { background: #F2EDE7; }
.hamburger:focus-visible {
  outline: 2px solid #BE3B1C;
  outline-offset: 2px;
}

.bar {
  display: block;
  width: 22px;
  height: 2px;
  background: #181410;
  border-radius: 2px;
  transition: transform 0.22s ease, opacity 0.22s ease;
  transform-origin: center;
}

/* Animate bars into an X when open */
.hamburger.open .bar-1 { transform: translateY(8px) rotate(45deg); }
.hamburger.open .bar-2 { opacity: 0; transform: scaleX(0); }
.hamburger.open .bar-3 { transform: translateY(-8px) rotate(-45deg); }

/* ── Mobile dropdown menu ─────────────────────────────────────────────────── */
.mobile-menu {
  display: none; /* shown only within the mobile media query */
  position: absolute;
  top: calc(100% + 2px); /* 2px = border-bottom thickness */
  left: 0;
  right: 0;
  background: #FFFFFF;
  border-bottom: 2px solid #181410;
  box-shadow: 0 8px 24px rgba(24,20,16,0.12);
  z-index: 99;
}

.mobile-menu-list {
  list-style: none;
  padding: 8px 0;
  margin: 0;
}

.mobile-menu-link {
  display: flex;
  align-items: center;
  padding: 14px 24px;
  font-family: 'Source Sans 3', system-ui, sans-serif;
  font-size: 1rem;
  font-weight: 600;
  color: #181410;
  text-decoration: none;
  min-height: 52px;
  border-bottom: 1px solid #E0DAD4;
  transition: background 0.12s, color 0.12s;
}

.mobile-menu-list li:last-child .mobile-menu-link {
  border-bottom: none;
}

.mobile-menu-link:hover        { background: #F2EDE7; color: #BE3B1C; }
.mobile-menu-link:focus-visible {
  outline: 2px solid #BE3B1C;
  outline-offset: -2px;
  background: #F2EDE7;
}

/* ── Backdrop ─────────────────────────────────────────────────────────────── */
.mobile-backdrop {
  display: none;
  position: fixed;
  inset: 0;
  background: rgba(24,20,16,0.35);
  z-index: 50;
}

/* ── Menu slide transition ────────────────────────────────────────────────── */
.menu-drop-enter-active { transition: opacity 0.18s ease, transform 0.18s ease; }
.menu-drop-leave-active { transition: opacity 0.14s ease, transform 0.14s ease; }
.menu-drop-enter-from  { opacity: 0; transform: translateY(-8px); }
.menu-drop-leave-to    { opacity: 0; transform: translateY(-8px); }

.fade-bg-enter-active  { transition: opacity 0.18s ease; }
.fade-bg-leave-active  { transition: opacity 0.14s ease; }
.fade-bg-enter-from    { opacity: 0; }
.fade-bg-leave-to      { opacity: 0; }

/* ── Responsive ───────────────────────────────────────────────────────────── */
@media (max-width: 640px) {
  .navbar       { padding: 0 16px; height: 64px; }
  .nav-logo-img { height: 40px; }

  /* Show hamburger, hide desktop slot content */
  .hamburger                   { display: flex; }
  .slot-right--collapsible     { display: none; }

  /* Show mobile menu and backdrop */
  .mobile-menu     { display: block; }
  .mobile-backdrop { display: block; }
}

@media (max-width: 400px) {
  .navbar       { padding: 0 14px; }
  .nav-logo-img { height: 36px; }
}

/* ── Reduced motion ───────────────────────────────────────────────────────── */
@media (prefers-reduced-motion: reduce) {
  .bar,
  .skip-link,
  .hamburger,
  .mobile-menu-link       { transition: none; }
  .menu-drop-enter-active,
  .menu-drop-leave-active,
  .fade-bg-enter-active,
  .fade-bg-leave-active   { transition: none; }
}
</style>
