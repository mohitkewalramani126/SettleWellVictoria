<template>
  <div v-if="!authenticated" class="gate" role="main" aria-label="Access password required">

    <!-- Layered background: warm dark base + slow-drifting mesh +
         topographic line pattern. All CSS, no images, no JS. -->
    <div class="gate-mesh" aria-hidden="true"></div>
    <div class="gate-topo" aria-hidden="true"></div>
    <div class="gate-vignette" aria-hidden="true"></div>

    <!-- Top-left brand rule + region tag. -->
    <div class="gate-corner" aria-hidden="true">
      <span class="corner-rule"></span>
      <span class="corner-label">Victoria</span>
    </div>

    <!-- Content sits directly on the backdrop. No card. -->
    <section class="gate-stage" role="dialog" aria-modal="true" aria-labelledby="gate-title">

      <!-- Logo on a soft halo so the JPEG edges read cleanly on the dark bg -->
      <div class="gate-logo-halo anim-1">
        <img
          src="/logo.jpeg"
          alt="SettleWell Victoria"
          class="gate-logo"
          width="104"
          height="104"
        />
      </div>

      <h1 id="gate-title" class="gate-name anim-2">SettleWell Victoria</h1>
      <span class="gate-rule anim-3" aria-hidden="true"></span>
      <p class="gate-tagline anim-3">
        For older Victorians planning their next move.
      </p>

      <form class="gate-form anim-4" @submit.prevent="attemptUnlock" novalidate>
        <label for="gate-password" class="sr-only">Access password</label>

        <div class="gate-field" :class="{ 'has-error': wrongPassword }">
          <input
            id="gate-password"
            ref="passwordInput"
            v-model="password"
            type="password"
            name="password"
            placeholder="Enter password"
            autocomplete="current-password"
            :aria-invalid="wrongPassword ? 'true' : 'false'"
            :aria-describedby="wrongPassword ? 'gate-error' : undefined"
            class="gate-input"
            :class="{ shake: wrongPassword }"
            @animationend="wrongPassword = false"
          />

          <button
            type="submit"
            class="gate-btn"
            :disabled="!password.length"
            aria-label="Submit password"
          >
            <span class="gate-btn-text">Continue</span>
            <span class="gate-btn-arrow" aria-hidden="true">→</span>
          </button>
        </div>

        <p
          v-if="wrongPassword"
          id="gate-error"
          class="gate-error"
          role="alert"
          aria-live="polite"
        >
          That password didn't match. Try again.
        </p>
      </form>

      <p class="gate-footnote anim-5">
        Public data from the Australian Bureau of Statistics, AIHW, DFFH
        and Crime Statistics Agency Victoria.
      </p>

    </section>

  </div>

  <slot v-else />
</template>

<script setup>
import { ref, onMounted } from 'vue';

const SESSION_KEY = 'sw_auth';
const CORRECT_PASSWORD = 'FIT5120TeamIEProjectTP22';

const authenticated = ref(false);
const password      = ref('');
const wrongPassword = ref(false);
const passwordInput = ref(null);

onMounted(() => {
  if (sessionStorage.getItem(SESSION_KEY) === '1') {
    authenticated.value = true;
  } else {
    passwordInput.value?.focus();
  }
});

function attemptUnlock() {
  if (password.value === CORRECT_PASSWORD) {
    sessionStorage.setItem(SESSION_KEY, '1');
    authenticated.value = true;
  } else {
    wrongPassword.value = true;
    password.value = '';
    passwordInput.value?.focus();
  }
}
</script>

<style scoped>
/* =====================================================================
   Stage
   ===================================================================== */
.gate {
  position: relative;
  min-height: 100vh;
  /* iOS Safari: dvh tracks the visible viewport so the centered
     card actually sits in the middle when the URL bar is showing. */
  min-height: 100dvh;
  display: flex;
  align-items: center;
  justify-content: center;
  padding: 32px 24px;
  overflow: hidden;
  background: #15110D;
  isolation: isolate;
}

/* =====================================================================
   Background layer 1 — slow-drifting warm gradient mesh
   ===================================================================== */
.gate-mesh {
  position: absolute;
  inset: -20%;
  z-index: 0;
  background:
    radial-gradient(circle at 22% 28%, rgba(190, 59, 28, 0.42)  0%, transparent 42%),
    radial-gradient(circle at 78% 18%, rgba(160, 80, 16, 0.32)  0%, transparent 48%),
    radial-gradient(circle at 50% 88%, rgba(45, 75, 142, 0.30)  0%, transparent 52%),
    radial-gradient(circle at 18% 78%, rgba(122, 44, 30, 0.34)  0%, transparent 46%);
  filter: blur(2px);
  animation: mesh-drift 32s ease-in-out infinite alternate;
}

@keyframes mesh-drift {
  0%   { transform: translate(0%, 0%)    scale(1); }
  50%  { transform: translate(-3%, 2%)   scale(1.06); }
  100% { transform: translate(2%, -2%)   scale(1.02); }
}

/* =====================================================================
   Background layer 2 — topographic contour lines, CSS-only
   ===================================================================== */
.gate-topo {
  position: absolute;
  inset: 0;
  z-index: 1;
  background-image:
    repeating-radial-gradient(
      ellipse at 30% 40%,
      rgba(255, 235, 210, 0.045) 0px,
      rgba(255, 235, 210, 0.045) 1px,
      transparent 1px,
      transparent 60px
    ),
    repeating-radial-gradient(
      ellipse at 80% 70%,
      rgba(255, 235, 210, 0.035) 0px,
      rgba(255, 235, 210, 0.035) 1px,
      transparent 1px,
      transparent 80px
    );
  opacity: 0.85;
  mix-blend-mode: screen;
}

/* =====================================================================
   Background layer 3 — vignette to settle the eye on the stage
   ===================================================================== */
.gate-vignette {
  position: absolute;
  inset: 0;
  z-index: 2;
  background: radial-gradient(ellipse at center, transparent 30%, rgba(0, 0, 0, 0.55) 95%);
  pointer-events: none;
}

/* =====================================================================
   Corner mark
   ===================================================================== */
.gate-corner {
  position: absolute;
  top: 28px;
  left: 32px;
  z-index: 5;
  display: flex;
  align-items: center;
  gap: 12px;
  color: rgba(255, 235, 210, 0.55);
  font-family: 'Source Sans 3', system-ui, sans-serif;
  font-size: 0.72rem;
  font-weight: 700;
  letter-spacing: 0.22em;
  text-transform: uppercase;
}

.corner-rule {
  display: inline-block;
  width: 28px;
  height: 1.5px;
  background: rgba(190, 59, 28, 0.7);
}

/* =====================================================================
   Stage (no card chrome — content sits directly on the backdrop)
   ===================================================================== */
.gate-stage {
  position: relative;
  z-index: 10;
  width: 100%;
  max-width: 440px;
  display: flex;
  flex-direction: column;
  align-items: center;
  text-align: center;
  padding: 16px 0;
}

/* =====================================================================
   Logo with halo
   ===================================================================== */
.gate-logo-halo {
  position: relative;
  margin-bottom: 28px;
  padding: 14px;
  border-radius: 24px;
  background: rgba(255, 255, 255, 0.06);
  backdrop-filter: blur(8px);
  -webkit-backdrop-filter: blur(8px);
  box-shadow:
    0 0 0 1px rgba(255, 235, 210, 0.08) inset,
    0 16px 40px rgba(0, 0, 0, 0.45),
    0 0 80px rgba(190, 59, 28, 0.18);
}

.gate-logo-halo::before {
  content: '';
  position: absolute;
  inset: -28px;
  border-radius: 50%;
  background: radial-gradient(circle, rgba(190, 59, 28, 0.30) 0%, transparent 60%);
  z-index: -1;
  filter: blur(8px);
  animation: halo-pulse 5s ease-in-out infinite;
}

@keyframes halo-pulse {
  0%, 100% { opacity: 0.55; transform: scale(1); }
  50%      { opacity: 0.85; transform: scale(1.08); }
}

.gate-logo {
  display: block;
  width: 104px;
  height: 104px;
  object-fit: contain;
  border-radius: 16px;
}

/* =====================================================================
   Wordmark
   ===================================================================== */
.gate-name {
  margin: 0;
  font-family: 'Bitter', Georgia, serif;
  font-weight: 900;
  font-size: 2.1rem;
  letter-spacing: -0.02em;
  line-height: 1.05;
  color: #FFFFFF;
  text-shadow: 0 2px 24px rgba(0, 0, 0, 0.4);
}

.gate-rule {
  display: block;
  width: 56px;
  height: 2px;
  margin: 18px auto 16px;
  background: linear-gradient(90deg, transparent, #BE3B1C, transparent);
}

.gate-tagline {
  margin: 0 0 38px;
  font-family: 'Source Sans 3', system-ui, sans-serif;
  font-size: 0.98rem;
  font-weight: 400;
  color: rgba(255, 235, 210, 0.78);
  line-height: 1.5;
  letter-spacing: 0.01em;
}

/* =====================================================================
   Form
   ===================================================================== */
.gate-form {
  width: 100%;
  display: flex;
  flex-direction: column;
  align-items: stretch;
  gap: 12px;
}

.gate-field {
  display: flex;
  align-items: center;
  gap: 0;
  width: 100%;
  background: rgba(255, 255, 255, 0.92);
  border-radius: 10px;
  padding: 4px;
  box-shadow:
    0 1px 0 rgba(255, 255, 255, 0.18) inset,
    0 12px 32px rgba(0, 0, 0, 0.35),
    0 2px 8px rgba(0, 0, 0, 0.25);
  transition: box-shadow 0.18s ease, transform 0.18s ease;
}

.gate-field:focus-within {
  background: #FFFFFF;
  box-shadow:
    0 1px 0 rgba(255, 255, 255, 0.2) inset,
    0 0 0 3px rgba(190, 59, 28, 0.32),
    0 16px 40px rgba(0, 0, 0, 0.45);
  transform: translateY(-1px);
}

.gate-field.has-error {
  box-shadow:
    0 1px 0 rgba(255, 255, 255, 0.2) inset,
    0 0 0 3px rgba(155, 35, 35, 0.32),
    0 16px 40px rgba(0, 0, 0, 0.45);
}

.gate-input {
  flex: 1;
  min-width: 0;
  height: 52px;
  padding: 0 18px;
  border: none;
  background: transparent;
  font-family: 'Source Sans 3', system-ui, sans-serif;
  font-size: 1rem;
  font-weight: 500;
  color: #181410;
  outline: none;
  letter-spacing: 0.02em;
}

.gate-input::placeholder {
  color: #B0AAA5;
  font-weight: 400;
}

/* Wrong-password shake */
@keyframes shake {
  0%, 100% { transform: translateX(0); }
  20%      { transform: translateX(-6px); }
  40%      { transform: translateX(6px); }
  60%      { transform: translateX(-4px); }
  80%      { transform: translateX(4px); }
}

.gate-input.shake {
  animation: shake 0.4s ease;
}

.gate-btn {
  display: inline-flex;
  align-items: center;
  gap: 8px;
  height: 52px;
  padding: 0 22px;
  border: none;
  border-radius: 8px;
  background: linear-gradient(135deg, #BE3B1C 0%, #9B2811 100%);
  color: #FFFFFF;
  font-family: 'Source Sans 3', system-ui, sans-serif;
  font-size: 0.96rem;
  font-weight: 700;
  letter-spacing: 0.03em;
  cursor: pointer;
  transition: filter 0.16s ease, transform 0.16s ease, box-shadow 0.16s ease;
  box-shadow: 0 4px 12px rgba(190, 59, 28, 0.4);
}

.gate-btn:hover:not(:disabled) {
  filter: brightness(1.08);
  transform: translateY(-1px);
  box-shadow: 0 6px 18px rgba(190, 59, 28, 0.55);
}

.gate-btn:active:not(:disabled) {
  transform: translateY(0);
}

.gate-btn:disabled {
  opacity: 0.32;
  cursor: not-allowed;
  box-shadow: none;
}

.gate-btn:focus-visible {
  outline: 2px solid #FFFFFF;
  outline-offset: 3px;
}

.gate-btn-arrow {
  font-size: 1.1rem;
  transition: transform 0.18s ease;
}

.gate-btn:hover:not(:disabled) .gate-btn-arrow {
  transform: translateX(3px);
}

.gate-error {
  margin: 0;
  font-family: 'Source Sans 3', system-ui, sans-serif;
  font-size: 0.86rem;
  font-weight: 500;
  color: #FFC7B6;
  text-align: left;
  padding: 0 4px;
  letter-spacing: 0.01em;
}

/* =====================================================================
   Footnote
   ===================================================================== */
.gate-footnote {
  margin: 40px 0 0;
  font-family: 'Source Sans 3', system-ui, sans-serif;
  font-size: 0.74rem;
  color: rgba(255, 235, 210, 0.45);
  line-height: 1.55;
  max-width: 360px;
  letter-spacing: 0.01em;
}

/* =====================================================================
   Entry animations — staggered fade-up
   ===================================================================== */
@keyframes fade-up {
  from { opacity: 0; transform: translateY(14px); }
  to   { opacity: 1; transform: translateY(0); }
}

@keyframes fade-in {
  from { opacity: 0; }
  to   { opacity: 1; }
}

.anim-1 { animation: fade-up 0.7s cubic-bezier(0.22, 1, 0.36, 1) 0.05s both; }
.anim-2 { animation: fade-up 0.7s cubic-bezier(0.22, 1, 0.36, 1) 0.20s both; }
.anim-3 { animation: fade-up 0.7s cubic-bezier(0.22, 1, 0.36, 1) 0.32s both; }
.anim-4 { animation: fade-up 0.7s cubic-bezier(0.22, 1, 0.36, 1) 0.46s both; }
.anim-5 { animation: fade-in 0.9s ease 0.65s both; }

/* =====================================================================
   Screen-reader-only
   ===================================================================== */
.sr-only {
  position: absolute;
  width: 1px; height: 1px;
  padding: 0; margin: -1px;
  overflow: hidden;
  clip: rect(0, 0, 0, 0);
  border: 0;
}

/* =====================================================================
   Responsive
   ===================================================================== */
@media (max-width: 560px) {
  .gate { padding: 28px 20px; }
  .gate-corner { top: 20px; left: 22px; font-size: 0.66rem; }
  .gate-logo-halo { padding: 12px; margin-bottom: 22px; }
  .gate-logo      { width: 84px; height: 84px; }
  .gate-name      { font-size: 1.7rem; }
  .gate-tagline   { font-size: 0.92rem; margin-bottom: 30px; }
  .gate-field     { flex-wrap: wrap; gap: 6px; padding: 6px; }
  .gate-input     { flex-basis: 100%; height: 50px; padding: 0 14px; }
  .gate-btn       { flex: 1; justify-content: center; height: 48px; }
  .gate-footnote  { font-size: 0.7rem; margin-top: 32px; }
}

/* =====================================================================
   Reduced motion
   ===================================================================== */
@media (prefers-reduced-motion: reduce) {
  .gate-mesh,
  .gate-logo-halo::before {
    animation: none;
  }
  .anim-1, .anim-2, .anim-3, .anim-4, .anim-5 {
    animation: none;
    opacity: 1;
    transform: none;
  }
  .gate-input.shake { animation: none; }
  .gate-field,
  .gate-btn,
  .gate-btn-arrow { transition: none; }
}
</style>
