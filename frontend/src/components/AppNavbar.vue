<template>
  <nav class="navbar" :aria-label="ariaLabel">
    <div class="nav-left">
      <RouterLink to="/" class="nav-logo-link" aria-label="SettleWell Victoria - back to home">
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
      <slot name="right" />
    </div>
  </nav>
</template>

<script setup>
import { RouterLink } from 'vue-router';

defineProps({
  ariaLabel:  { type: String, default: 'Site navigation' },
  logoWidth:  { type: Number, default: 180 },
  logoHeight: { type: Number, default: 54 },
});
</script>

<style scoped>
.navbar {
  background: #FFFFFF;
  border-bottom: 2px solid #181410;
  padding: 0 32px;
  height: 72px;
  display: flex;
  align-items: center;
  justify-content: space-between;
  position: sticky;
  top: 0;
  z-index: 10;
}

.nav-left {
  display: flex;
  align-items: center;
  gap: 20px;
  min-width: 0;
}

.nav-right {
  display: flex;
  align-items: center;
  gap: 16px;
  flex-shrink: 0;
}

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

@media (max-width: 720px) {
  .navbar { padding: 0 16px; }
}
</style>
