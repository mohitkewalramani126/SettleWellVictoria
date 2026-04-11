<template>
  <div class="page">

    <nav class="navbar" aria-label="Site navigation">
      <RouterLink to="/" class="nav-logo" aria-label="SettleWell Victoria - go to home">
        <img
          src="/logo.jpeg"
          alt="SettleWell Victoria"
          width="180"
          height="54"
          fetchpriority="high"
          class="nav-logo-img"
        />
      </RouterLink>
    </nav>

    <main class="content" role="main">

      <!-- aria-hidden: the number is decorative. The <h1> below says what happened. -->
      <p class="big-num" aria-hidden="true">404</p>

      <h1>Page not found</h1>

      <p class="detail">
        The link you followed does not exist or the area you searched for
        is not in our dataset yet. Try searching from the home page.
      </p>

      <RouterLink to="/" class="home-link">
        Back to home
      </RouterLink>

    </main>

    <footer class="footer" role="contentinfo">
      <p>Built for Victorians planning their next move.</p>
    </footer>

  </div>
</template>

<script setup>
import { RouterLink } from 'vue-router';
</script>

<style scoped>
/* ── Design tokens - same as HomeView and AreaDashboardView ───────────────── */
.page {
  --bg:      #FAFAF8;
  --black:   #181410;
  --rust:    #BE3B1C;
  --border:  #E0DAD4;
  --white:   #FFFFFF;
  --muted:   #706B67;

  --font-display: 'Bitter', Georgia, serif;
  --font-body: 'Source Sans 3', system-ui, sans-serif;

  min-height: 100vh;
  display: flex;
  flex-direction: column;
  background: var(--bg);
  font-family: var(--font-body);
  font-size: 18px;
  color: var(--black);
}

/* ── Navbar ───────────────────────────────────────────────────────────────── */
.navbar {
  background: var(--white);
  border-bottom: 2px solid var(--black);
  padding: 0 48px;
  height: 72px;
  display: flex;
  align-items: center;
}

.nav-logo {
  display: flex;
  align-items: center;
  text-decoration: none;
  min-height: 44px;
}

.nav-logo:focus-visible {
  outline: 2px solid var(--rust);
  outline-offset: 4px;
}

/* mix-blend-mode removes white JPEG background on the white navbar */
.nav-logo-img {
  height: 56px;
  width: auto;
  display: block;
  object-fit: contain;
  mix-blend-mode: multiply;
}

/* ── Main content ─────────────────────────────────────────────────────────── */
.content {
  flex: 1;
  display: flex;
  flex-direction: column;
  align-items: center;
  justify-content: center;
  text-align: center;
  padding: 64px 24px;
}

@keyframes fadeUp {
  from { opacity: 0; transform: translateY(16px); }
  to   { opacity: 1; transform: translateY(0); }
}

@media (prefers-reduced-motion: reduce) {
  .big-num, h1, .detail, .home-link { animation: none !important; opacity: 1 !important; }
}

/* Large decorative number - low opacity so it reads as texture, not content */
.big-num {
  font-family: var(--font-display);
  font-size: clamp(6rem, 20vw, 12rem);
  font-weight: 900;
  color: var(--border);
  line-height: 1;
  margin-bottom: 16px;
  letter-spacing: -0.04em;
  animation: fadeUp 0.5s ease forwards;
  opacity: 0;
  user-select: none;
}

h1 {
  font-family: var(--font-display);
  font-size: clamp(1.8rem, 4vw, 2.6rem);
  font-weight: 900;
  color: var(--black);
  margin-bottom: 20px;
  letter-spacing: -0.02em;
  animation: fadeUp 0.5s ease 0.1s forwards;
  opacity: 0;
}

.detail {
  font-size: 1rem;
  color: var(--muted);
  max-width: 440px;
  line-height: 1.7;
  margin-bottom: 40px;
  font-weight: 300;
  animation: fadeUp 0.5s ease 0.2s forwards;
  opacity: 0;
}

/* RouterLink styled as a button - correct semantics for permanent navigation */
.home-link {
  display: inline-flex;
  align-items: center;
  justify-content: center;
  background: var(--black);
  color: #fff;
  text-decoration: none;
  border-radius: 4px;
  padding: 14px 36px;
  font-family: var(--font-body);
  font-size: 1rem;
  font-weight: 600;
  letter-spacing: 0.02em;
  min-height: 44px;
  transition: background 0.18s;
  animation: fadeUp 0.5s ease 0.3s forwards;
  opacity: 0;
}

.home-link:hover      { background: var(--rust); }
.home-link:focus-visible {
  outline: 2px solid var(--rust);
  outline-offset: 3px;
}

/* ── Footer ───────────────────────────────────────────────────────────────── */
.footer {
  text-align: center;
  padding: 28px 24px;
  border-top: 1px solid var(--border);
}

.footer p {
  font-size: 0.85rem;
  color: var(--muted);
  font-weight: 300;
}

/* ── Responsive ───────────────────────────────────────────────────────────── */
@media (max-width: 480px) {
  .navbar  { padding: 0 20px; }
  .content { padding: 48px 20px; }
}
</style>
