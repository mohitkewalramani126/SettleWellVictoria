<!--
  Back-to-top button: appears after the user scrolls 300px down.
  Position: fixed bottom-right, clear of the page content.
  Respects prefers-reduced-motion (instant scroll if true).
-->
<template>
  <Transition name="btt">
    <button
      v-if="visible"
      type="button"
      class="btt-btn"
      aria-label="Back to top of page"
      @click="scrollToTop"
    >
      <svg width="18" height="18" viewBox="0 0 18 18" fill="none" aria-hidden="true">
        <path d="M3 12 L9 6 L15 12" stroke="currentColor" stroke-width="2.2"
              stroke-linecap="round" stroke-linejoin="round"/>
      </svg>
    </button>
  </Transition>
</template>

<script setup>
import { onMounted, onUnmounted, ref } from 'vue';

const visible = ref(false);
const THRESHOLD = 300;

function onScroll() {
  visible.value = window.scrollY > THRESHOLD;
}

function scrollToTop() {
  const reduceMotion = window.matchMedia('(prefers-reduced-motion: reduce)').matches;
  window.scrollTo({ top: 0, behavior: reduceMotion ? 'auto' : 'smooth' });
}

onMounted(() => window.addEventListener('scroll', onScroll, { passive: true }));
onUnmounted(() => window.removeEventListener('scroll', onScroll));
</script>

<style scoped>
.btt-btn {
  position: fixed;
  bottom: 28px;
  right: 24px;
  z-index: 90;
  width: 44px;
  height: 44px;
  border-radius: 50%;
  background: #181410;
  color: #FFFFFF;
  border: none;
  cursor: pointer;
  display: flex;
  align-items: center;
  justify-content: center;
  box-shadow: 0 4px 16px rgba(24,20,16,0.22);
  transition: background 0.15s, transform 0.15s, box-shadow 0.15s;
}
.btt-btn:hover {
  background: #BE3B1C;
  transform: translateY(-2px);
  box-shadow: 0 6px 20px rgba(190,59,28,0.28);
}
.btt-btn:focus-visible {
  outline: 2px solid #BE3B1C;
  outline-offset: 3px;
}
.btt-btn:active { transform: translateY(0); }

/* Slide-up fade on enter, fade on leave */
.btt-enter-active { transition: opacity 0.2s ease, transform 0.2s ease; }
.btt-leave-active { transition: opacity 0.18s ease, transform 0.18s ease; }
.btt-enter-from   { opacity: 0; transform: translateY(8px); }
.btt-leave-to     { opacity: 0; transform: translateY(4px); }
</style>
