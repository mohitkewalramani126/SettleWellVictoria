<!--
  Inline term wrapper. Renders the text inside the slot with a dotted
  rust underline and a small info dot; click opens a popover with the
  short definition and a "See full glossary" link to the matching
  anchor on /glossary. Keyboard-friendly (Enter / Space to open, Esc
  to close), Teleport'd to <body> so it never gets clipped by parent
  overflow boxes.
-->
<template>
  <span class="gloss-wrap">
    <button
      type="button"
      class="gloss-term"
      :aria-expanded="open ? 'true' : 'false'"
      :aria-describedby="open ? popoverId : null"
      ref="triggerEl"
      @click="toggle"
      @keydown.escape="close"
    >
      <span class="gloss-text"><slot>{{ term?.label }}</slot></span>
      <span class="gloss-icon" aria-hidden="true">i</span>
    </button>

    <Teleport to="body">
      <div
        v-if="open && term"
        :id="popoverId"
        class="gloss-popover"
        role="dialog"
        :aria-labelledby="popoverId + '-title'"
        :style="popoverStyle"
        ref="popoverEl"
        @keydown.escape="close"
      >
        <div class="gloss-pop-head">
          <p :id="popoverId + '-title'" class="gloss-pop-label">{{ term.label }}</p>
          <p v-if="term.title && term.title !== term.label" class="gloss-pop-title">
            {{ term.title }}
          </p>
        </div>
        <p class="gloss-pop-body">{{ term.short }}</p>
        <RouterLink
          :to="{ name: 'glossary', hash: '#term-' + termKey }"
          class="gloss-pop-link"
          @click="close"
        >See full glossary →</RouterLink>
      </div>
    </Teleport>
  </span>
</template>

<script setup>
import { computed, nextTick, onBeforeUnmount, ref, watch } from 'vue';
import { RouterLink } from 'vue-router';
import { useGlossary } from '../composables/useGlossary';

const props = defineProps({
  termKey: { type: String, required: true },
});

const { get } = useGlossary();
const term = computed(() => get(props.termKey));

const open         = ref(false);
const triggerEl    = ref(null);
const popoverEl    = ref(null);
const popoverStyle = ref({});

// Unique id per instance so multiple terms on the same page each
// pair with their own popover for aria-describedby.
const popoverId = computed(
  () => `gloss-${props.termKey}-${Math.floor(Math.random() * 1e6)}`
);

// Position the popover under the trigger. Falls back to right-anchored
// when it would overflow the viewport edge; on mobile it stretches to
// 92vw centred so the body copy stays readable.
function position() {
  if (!triggerEl.value) return;
  const rect = triggerEl.value.getBoundingClientRect();
  const popW = Math.min(300, window.innerWidth - 32);
  let left = rect.left + window.scrollX;
  let top  = rect.bottom + window.scrollY + 8;
  if (left + popW > window.innerWidth - 16) {
    left = Math.max(16, window.innerWidth - popW - 16);
  }
  popoverStyle.value = {
    left:  `${left}px`,
    top:   `${top}px`,
    width: `${popW}px`,
  };
}

function toggle() {
  open.value ? close() : openPopover();
}

async function openPopover() {
  open.value = true;
  await nextTick();
  position();
}

async function close() {
  if (!open.value) return;
  open.value = false;
  await nextTick();
  triggerEl.value?.focus();
}

function onOutsideClick(e) {
  if (!open.value) return;
  if (popoverEl.value?.contains(e.target)) return;
  if (triggerEl.value?.contains(e.target)) return;
  close();
}

function onDocKey(e) {
  if (e.key === 'Escape') close();
}

watch(open, (v) => {
  if (v) {
    window.addEventListener('scroll', position, true);
    window.addEventListener('resize', position);
    window.addEventListener('mousedown', onOutsideClick);
    document.addEventListener('keydown', onDocKey);
  } else {
    window.removeEventListener('scroll', position, true);
    window.removeEventListener('resize', position);
    window.removeEventListener('mousedown', onOutsideClick);
    document.removeEventListener('keydown', onDocKey);
  }
});

onBeforeUnmount(() => {
  window.removeEventListener('scroll', position, true);
  window.removeEventListener('resize', position);
  window.removeEventListener('mousedown', onOutsideClick);
  document.removeEventListener('keydown', onDocKey);
});
</script>

<style scoped>
.gloss-wrap { display: inline; position: relative; }

.gloss-term {
  display: inline;
  padding: 0;
  margin: 0;
  background: transparent;
  border: 0;
  font: inherit;
  color: inherit;
  cursor: help;
  text-decoration: underline dotted #BE3B1C;
  text-underline-offset: 3px;
  text-decoration-thickness: 1.5px;
  border-radius: 2px;
  transition: color 0.12s ease;
}
.gloss-term:hover                 { color: #BE3B1C; }
.gloss-term[aria-expanded="true"] { color: #BE3B1C; }
.gloss-term:focus-visible {
  outline: 2px solid #BE3B1C;
  outline-offset: 2px;
}

.gloss-text { /* inline so the slot text wraps naturally with body copy */ }

.gloss-icon {
  display: inline-flex;
  align-items: center;
  justify-content: center;
  width: 14px;
  height: 14px;
  margin-left: 3px;
  background: #BE3B1C;
  color: #FFFFFF;
  border-radius: 50%;
  font-family: 'Bitter', Georgia, serif;
  font-style: italic;
  font-weight: 700;
  font-size: 0.62rem;
  line-height: 1;
  flex-shrink: 0;
  vertical-align: 1px;
}
</style>

<style>
/* Unscoped: the popover is teleported to <body>, outside this
   component's scope. Keep these selectors specific to .gloss-popover
   so they don't leak. */
.gloss-popover {
  position: absolute;
  z-index: 200;
  background: #FFFFFF;
  border: 1.5px solid #181410;
  border-left: 4px solid #BE3B1C;
  border-radius: 4px;
  padding: 14px 16px;
  box-shadow: 0 12px 28px rgba(24, 20, 16, 0.22);
  font-family: 'Source Sans 3', system-ui, sans-serif;
  font-size: 0.92rem;
  line-height: 1.55;
  color: #181410;
  animation: gloss-fade 0.16s ease-out;
}
@keyframes gloss-fade {
  from { opacity: 0; transform: translateY(-4px); }
  to   { opacity: 1; transform: translateY(0); }
}

.gloss-popover .gloss-pop-head  { margin-bottom: 8px; }
.gloss-popover .gloss-pop-label {
  margin: 0;
  font-family: 'Bitter', Georgia, serif;
  font-weight: 800;
  font-size: 1.05rem;
  letter-spacing: -0.01em;
  color: #181410;
}
.gloss-popover .gloss-pop-title {
  margin: 1px 0 0;
  font-size: 0.74rem;
  font-weight: 700;
  color: #706B67;
  text-transform: uppercase;
  letter-spacing: 0.08em;
}
.gloss-popover .gloss-pop-body { margin: 0 0 12px; }

.gloss-popover .gloss-pop-link {
  display: inline-flex;
  align-items: center;
  gap: 4px;
  font-size: 0.85rem;
  font-weight: 700;
  color: #BE3B1C;
  text-decoration: underline;
}
.gloss-popover .gloss-pop-link:hover { color: #98300F; }
.gloss-popover .gloss-pop-link:focus-visible {
  outline: 2px solid #BE3B1C;
  outline-offset: 2px;
  border-radius: 2px;
}

@media (prefers-reduced-motion: reduce) {
  .gloss-popover { animation: none; }
}

@media (max-width: 480px) {
  .gloss-popover { font-size: 0.88rem; padding: 12px 14px; }
}
</style>
