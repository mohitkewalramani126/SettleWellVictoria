<!--
  Shared footer for the iter 2 views. Mirrors the home-page footer's
  dark editorial aesthetic with a 3px rust top border, plus a row of
  links to the five tools so users can hop between them without going
  back to the home page.
-->
<template>
  <footer class="footer" role="contentinfo">
    <div class="footer-inner">
      <RouterLink
        to="/"
        class="footer-logo-link"
        aria-label="SettleWell Victoria - home"
      >
        <span class="footer-logo-wrap">
          <img
            src="/logo.jpeg"
            alt="SettleWell Victoria"
            class="footer-logo-img"
            width="160"
            height="48"
            loading="lazy"
          />
        </span>
      </RouterLink>

      <nav class="footer-tools" aria-label="Tools">
        <RouterLink :to="{ name: 'map' }"            class="footer-tool">Map</RouterLink>
        <RouterLink :to="{ name: 'isolation' }"      class="footer-tool">Isolation</RouterLink>
        <RouterLink :to="{ name: 'affordability' }"  class="footer-tool">Affordability</RouterLink>
        <RouterLink :to="{ name: 'health-gap' }"     class="footer-tool">Health gap</RouterLink>
        <RouterLink :to="{ name: 'care-navigator' }" class="footer-tool">Care</RouterLink>
      </nav>

      <p class="footer-copy">
        Built for Victorians planning their next move.
        Data from ABS 2021, DFFH 2025, AIHW 2024, the National Health Services Directory and Crime Statistics Agency Victoria.
      </p>
      <p class="footer-legal">
        General information only. Not financial or medical advice.
      </p>
    </div>
  </footer>
</template>

<script setup>
import { RouterLink } from 'vue-router';
</script>

<style scoped>
.footer {
  background: #181410;
  border-top: 3px solid #BE3B1C;
  padding: 52px 48px 44px;
  margin-top: auto;
  font-family: 'Source Sans 3', system-ui, sans-serif;
}

.footer-inner {
  max-width: 1100px;
  margin: 0 auto;
  display: flex;
  flex-direction: column;
  gap: 18px;
}

.footer-logo-link {
  display: inline-flex;
  text-decoration: none;
  min-height: 44px;
  align-items: center;
}
.footer-logo-link:focus-visible {
  outline: 2px solid rgba(255,255,255,0.7);
  outline-offset: 4px;
  border-radius: 6px;
}

.footer-logo-wrap {
  background: #FFFFFF;
  border-radius: 6px;
  padding: 8px 14px;
  display: inline-flex;
  align-items: center;
}
.footer-logo-img {
  height: 44px;
  width: auto;
  display: block;
  object-fit: contain;
}

.footer-tools {
  display: flex;
  flex-wrap: wrap;
  gap: 6px 22px;
  padding: 14px 0;
  border-top: 1px solid rgba(255,255,255,0.12);
  border-bottom: 1px solid rgba(255,255,255,0.12);
}

.footer-tool {
  font-size: 0.88rem;
  font-weight: 600;
  color: rgba(255,255,255,0.8);
  text-decoration: none;
  padding: 8px 4px;
  position: relative;
  letter-spacing: 0.02em;
  transition: color 0.15s;
  min-height: 44px;
  display: inline-flex;
  align-items: center;
}
.footer-tool::after {
  content: '';
  position: absolute;
  left: 4px; right: 4px; bottom: 4px;
  height: 2px;
  background: #BE3B1C;
  transform: scaleX(0);
  transform-origin: left;
  transition: transform 0.18s ease;
}
.footer-tool:hover { color: #FFFFFF; }
.footer-tool:hover::after,
.footer-tool.router-link-active::after { transform: scaleX(1); }
.footer-tool:focus-visible {
  outline: 2px solid #BE3B1C;
  outline-offset: 2px;
  border-radius: 4px;
}

.footer-copy {
  font-size: 0.82rem;
  color: rgba(255,255,255,0.45);
  line-height: 1.75;
  max-width: 600px;
  font-weight: 300;
  margin: 0;
}

.footer-legal {
  font-size: 0.75rem;
  color: rgba(255,255,255,0.25);
  font-weight: 300;
  margin: 0;
  line-height: 1.6;
}

@media (max-width: 640px) {
  .footer { padding: 40px 20px 32px; }
  .footer-tools { gap: 4px 16px; }
  .footer-tool { font-size: 0.85rem; }
}
</style>
