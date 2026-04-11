<template>
  <div class="page">

    <nav class="navbar" aria-label="Site navigation">
      <RouterLink to="/" class="nav-logo" aria-label="SettleWell Victoria - go to home">
        <img
          src="/logo.jpeg"
          alt="SettleWell Victoria"
          width="140"
          height="42"
          fetchpriority="high"
          class="nav-logo-img"
        />
      </RouterLink>
    </nav>

    <main class="content" role="main">

      <!-- The large "404" is decorative - aria-hidden keeps screen readers
           from reading it as a heading, since the actual heading below
           says what happened in plain language. -->
      <p class="big-num" aria-hidden="true">404</p>

      <h1>Page not found</h1>

      <p class="detail">
        The link you followed does not exist or the area you searched for
        is not in our dataset yet. Try searching from the home page.
      </p>

      <!-- RouterLink styled as a button - better semantics than a button
           that calls router.push, since this is a permanent navigation. -->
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
// No logic needed - this is a static error page.
// RouterLink handles navigation back to home without JavaScript.
</script>

<style scoped>
/* ── Design tokens - same as the rest of the app ────────────────────────── */
.page {
  --cream:          #F5F0E8;
  --forest:         #1E4035;
  --forest-mid:     #2B5A47;
  --text-primary:   #1A1A1A;
  --text-secondary: #5C5650;
  --text-muted:     #9A948E;
  --border:         #E2DBD0;

  min-height: 100vh;
  display: flex;
  flex-direction: column;
  background: var(--cream);

  /* Same subtle topographic gradient as the home page */
  background-image:
    radial-gradient(ellipse at 30% 70%, rgba(43,90,71,0.04) 0%, transparent 60%),
    radial-gradient(ellipse at 75% 15%, rgba(43,90,71,0.04) 0%, transparent 55%);

  font-family: 'DM Sans', sans-serif;
  font-size: 18px;
  color: var(--text-primary);
}

/* ── Navbar ───────────────────────────────────────────────────────────────── */
.navbar {
  background: rgba(255,255,255,0.96);
  backdrop-filter: blur(8px);
  -webkit-backdrop-filter: blur(8px);
  border-bottom: 1px solid var(--border);
  padding: 0 40px;
  height: 64px;
  display: flex;
  align-items: center;
}

.nav-logo {
  display: flex;
  align-items: center;
  text-decoration: none;
  min-height: 44px;
}

.nav-logo:hover { opacity: 0.85; }

.nav-logo-img {
  height: 40px;
  width: auto;
  display: block;
  object-fit: contain;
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

/* Large decorative number - intentionally muted so it reads as wallpaper,
   not as content. The real message is in the <h1> below it. */
.big-num {
  font-family: 'Playfair Display', serif;
  font-size: clamp(6rem, 20vw, 12rem);
  font-weight: 800;
  color: var(--border);
  line-height: 1;
  margin-bottom: 16px;
  letter-spacing: -0.04em;
  animation: fadeUp 0.5s ease forwards;
  opacity: 0;
  /* Prevents the huge number from adding a horizontal scrollbar on mobile */
  user-select: none;
}

h1 {
  font-family: 'Playfair Display', serif;
  font-size: clamp(1.8rem, 4vw, 2.6rem);
  font-weight: 700;
  color: var(--text-primary);
  margin-bottom: 20px;
  animation: fadeUp 0.5s ease 0.1s forwards;
  opacity: 0;
}

.detail {
  font-size: 1rem;
  color: var(--text-secondary);
  max-width: 440px;
  line-height: 1.7;
  margin-bottom: 40px;
  font-weight: 300;
  animation: fadeUp 0.5s ease 0.2s forwards;
  opacity: 0;
}

/* Styled as a button but using <RouterLink> for correct link semantics */
.home-link {
  display: inline-flex;
  align-items: center;
  justify-content: center;
  background: var(--forest);
  color: #fff;
  text-decoration: none;
  border-radius: 10px;
  padding: 14px 36px;
  font-family: 'DM Sans', sans-serif;
  font-size: 1rem;
  font-weight: 500;
  min-height: 44px;
  transition: background 0.2s;
  animation: fadeUp 0.5s ease 0.3s forwards;
  opacity: 0;
}

.home-link:hover {
  background: var(--forest-mid);
}

.home-link:focus-visible {
  outline: 3px solid var(--forest);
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
  color: var(--text-muted);
  font-weight: 300;
}

/* ── Responsive ───────────────────────────────────────────────────────────── */
@media (max-width: 480px) {
  .navbar { padding: 0 20px; }
  .content { padding: 48px 20px; }
}
</style>
