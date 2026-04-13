<template>
  <div v-if="!authenticated" class="gate-bg" role="main" aria-label="Access password required">

    <div class="gate-card" role="dialog" aria-modal="true" aria-labelledby="gate-title">

      <!-- Logo -->
      <img
        src="/logo.jpeg"
        alt="SettleWell Victoria"
        class="gate-logo"
        width="72"
        height="72"
      />

      <h1 id="gate-title" class="gate-app-name">SettleWell Victoria</h1>
      <p class="gate-subtitle">Enter the access password to continue</p>

      <!-- Project tag -->
      <div class="gate-project-tag" aria-label="Project identifier">
        FIT5120 TeamIEProject
      </div>

      <!-- Team table -->
      <table class="gate-team" aria-label="Project team members">
        <tbody>
          <tr v-for="member in team" :key="member.name">
            <td class="gate-member-name">{{ member.name }}</td>
            <td class="gate-member-id">{{ member.id }}</td>
          </tr>
        </tbody>
      </table>

      <!-- Password form -->
      <form class="gate-form" @submit.prevent="attemptUnlock" novalidate>
        <label for="gate-password" class="sr-only">Access password</label>
        <input
          id="gate-password"
          ref="passwordInput"
          v-model="password"
          type="password"
          name="password"
          placeholder="Password"
          autocomplete="current-password"
          :aria-invalid="wrongPassword ? 'true' : 'false'"
          :aria-describedby="wrongPassword ? 'gate-error' : undefined"
          class="gate-input"
          :class="{ shake: wrongPassword }"
          @animationend="wrongPassword = false"
        />

        <p
          v-if="wrongPassword"
          id="gate-error"
          class="gate-error"
          role="alert"
          aria-live="polite"
        >
          Wrong password. Try again.
        </p>

        <button
          type="submit"
          class="gate-btn"
          :disabled="!password.length"
          aria-label="Submit password"
        >
          Enter
        </button>
      </form>

    </div>

  </div>

  <!-- Once authenticated, render the actual app -->
  <slot v-else />
</template>

<script setup>
import { ref, onMounted } from 'vue';

// Session key - using sessionStorage so auth clears when the browser tab closes
const SESSION_KEY = 'sw_auth';
// Password stored as a plain constant - this is a low-security classroom gate,
// not a production auth system. Keep it simple.
const CORRECT_PASSWORD = 'FIT5120TeamIEProjectTP22';

const authenticated = ref(false);
const password      = ref('');
const wrongPassword = ref(false);
const passwordInput = ref(null);

const team = [
  { name: 'Anmol Salwan',        id: '34560203' },
  { name: 'Leticia Liao',        id: '34578544' },
  { name: 'Mohit Kewalramani',     id: '34460810' },
  { name: 'Sheng Lai',           id: '35208856' },
  { name: 'Shunda Song',         id: '34665226' },
  { name: 'Yash Doshi',          id: '35202580' },
];

onMounted(() => {
  // Check if this session has already authenticated
  if (sessionStorage.getItem(SESSION_KEY) === '1') {
    authenticated.value = true;
  } else {
    // Focus the password input on mount for keyboard users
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
/* ── Full-screen gate background ──────────────────────────────────────────── */
.gate-bg {
  min-height: 100vh;
  display: flex;
  align-items: center;
  justify-content: center;
  padding: 24px;
  background:
    radial-gradient(ellipse at 30% 20%, rgba(190,59,28,0.18) 0%, transparent 60%),
    radial-gradient(ellipse at 80% 80%, rgba(24,20,16,0.35) 0%, transparent 60%),
    linear-gradient(145deg, #1a1210 0%, #2d1a10 40%, #181410 100%);
}

/* ── Card ─────────────────────────────────────────────────────────────────── */
.gate-card {
  background: #FFFFFF;
  border-radius: 14px;
  padding: 40px 36px 36px;
  width: 100%;
  max-width: 400px;
  display: flex;
  flex-direction: column;
  align-items: center;
  box-shadow:
    0 24px 64px rgba(0,0,0,0.45),
    0 4px 16px rgba(0,0,0,0.2);
  animation: cardIn 0.4s cubic-bezier(0.22, 1, 0.36, 1) forwards;
}

@keyframes cardIn {
  from { opacity: 0; transform: translateY(24px) scale(0.97); }
  to   { opacity: 1; transform: translateY(0) scale(1); }
}

/* ── Logo ─────────────────────────────────────────────────────────────────── */
.gate-logo {
  width: 72px;
  height: 72px;
  object-fit: contain;
  border-radius: 16px;
  margin-bottom: 18px;
  box-shadow: 0 4px 12px rgba(24,20,16,0.15);
}

/* ── Headings ─────────────────────────────────────────────────────────────── */
.gate-app-name {
  font-family: 'Bitter', Georgia, serif;
  font-size: 1.5rem;
  font-weight: 900;
  color: #181410;
  margin: 0 0 6px;
  letter-spacing: -0.02em;
  text-align: center;
}

.gate-subtitle {
  font-family: 'Source Sans 3', system-ui, sans-serif;
  font-size: 0.88rem;
  color: #706B67;
  margin: 0 0 20px;
  text-align: center;
  font-weight: 300;
  line-height: 1.5;
}

/* ── Project tag ──────────────────────────────────────────────────────────── */
.gate-project-tag {
  font-family: 'Source Sans 3', system-ui, sans-serif;
  font-size: 0.68rem;
  font-weight: 700;
  color: #BE3B1C;
  text-transform: uppercase;
  letter-spacing: 0.14em;
  margin-bottom: 14px;
  text-align: center;
}

/* ── Team table ───────────────────────────────────────────────────────────── */
.gate-team {
  width: 100%;
  border-collapse: collapse;
  margin-bottom: 24px;
  font-family: 'Source Sans 3', system-ui, sans-serif;
}

.gate-member-name,
.gate-member-id {
  padding: 6px 4px;
  font-size: 0.82rem;
  border-bottom: 1px solid #F0EDE9;
  line-height: 1.3;
}

.gate-member-name {
  color: #3A3330;
  font-weight: 500;
  text-align: left;
}

.gate-member-id {
  color: #9A948E;
  font-weight: 400;
  text-align: right;
  font-variant-numeric: tabular-nums;
  letter-spacing: 0.04em;
}

.gate-team tr:last-child .gate-member-name,
.gate-team tr:last-child .gate-member-id {
  border-bottom: none;
}

/* ── Form ─────────────────────────────────────────────────────────────────── */
.gate-form {
  width: 100%;
  display: flex;
  flex-direction: column;
  gap: 10px;
}

.gate-input {
  width: 100%;
  height: 48px;
  padding: 0 16px;
  border: 1.5px solid #E0DAD4;
  border-radius: 6px;
  font-family: 'Source Sans 3', system-ui, sans-serif;
  font-size: 1rem;
  color: #181410;
  background: #FAFAF8;
  outline: none;
  transition: border-color 0.15s, box-shadow 0.15s;
  box-sizing: border-box;
}

.gate-input::placeholder { color: #B0AAA5; }

.gate-input:focus {
  border-color: #BE3B1C;
  box-shadow: 0 0 0 3px rgba(190,59,28,0.12);
  background: #FFFFFF;
}

.gate-input[aria-invalid="true"] {
  border-color: #9B2323;
  box-shadow: 0 0 0 3px rgba(155,35,35,0.1);
}

/* Shake animation for wrong password */
@keyframes shake {
  0%, 100% { transform: translateX(0); }
  20%       { transform: translateX(-6px); }
  40%       { transform: translateX(6px); }
  60%       { transform: translateX(-4px); }
  80%       { transform: translateX(4px); }
}

.gate-input.shake {
  animation: shake 0.4s ease;
}

.gate-error {
  font-family: 'Source Sans 3', system-ui, sans-serif;
  font-size: 0.82rem;
  color: #9B2323;
  margin: 0;
  text-align: center;
  font-weight: 500;
}

.gate-btn {
  height: 48px;
  background: #181410;
  color: #FFFFFF;
  border: none;
  border-radius: 6px;
  font-family: 'Source Sans 3', system-ui, sans-serif;
  font-size: 1rem;
  font-weight: 600;
  cursor: pointer;
  letter-spacing: 0.03em;
  transition: background 0.16s;
}

.gate-btn:hover:not(:disabled) { background: #BE3B1C; }
.gate-btn:disabled              { opacity: 0.4; cursor: not-allowed; }
.gate-btn:focus-visible {
  outline: 2px solid #BE3B1C;
  outline-offset: 2px;
}

/* ── Screen reader only ───────────────────────────────────────────────────── */
.sr-only {
  position: absolute;
  width: 1px; height: 1px;
  padding: 0; margin: -1px;
  overflow: hidden;
  clip: rect(0,0,0,0);
  border: 0;
}

/* ── Responsive ───────────────────────────────────────────────────────────── */
@media (max-width: 480px) {
  .gate-card    { padding: 32px 24px 28px; border-radius: 10px; }
  .gate-logo    { width: 60px; height: 60px; }
  .gate-app-name { font-size: 1.3rem; }
}

/* ── Reduced motion ───────────────────────────────────────────────────────── */
@media (prefers-reduced-motion: reduce) {
  .gate-card              { animation: none; }
  .gate-input.shake       { animation: none; }
  .gate-input, .gate-btn  { transition: none; }
}
</style>
