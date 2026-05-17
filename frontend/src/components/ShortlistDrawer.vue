<!--
  Slide-in panel that lists the comparison shortlist (up to 4 SA2s)
  with remove buttons and a Compare CTA when the user has at least
  two areas. Rendered via Teleport so it overlays the whole app
  regardless of where the trigger sits.
-->
<template>
  <Teleport to="body">
    <Transition name="drawer-fade">
      <div
        v-if="open"
        class="backdrop"
        aria-hidden="true"
        @click="$emit('close')"
      ></div>
    </Transition>

    <Transition name="drawer-slide">
      <aside
        v-if="open"
        class="drawer"
        role="dialog"
        aria-modal="true"
        aria-labelledby="drawer-title"
        @keydown.escape="$emit('close')"
      >
        <header class="drawer-head">
          <h2 id="drawer-title" class="drawer-title">Your shortlist</h2>
          <button
            type="button"
            class="close-btn"
            aria-label="Close shortlist"
            @click="$emit('close')"
          >×</button>
        </header>

        <p class="drawer-sub">
          Add up to {{ shortlist.MAX_CODES }} areas, then compare them
          side by side.
        </p>

        <ul v-if="shortlist.count.value > 0" class="list" role="list">
          <li v-for="code in shortlist.codes.value" :key="code" class="list-item">
            <div class="item-meta">
              <p class="item-name">{{ labelFor(code) }}</p>
            </div>
            <div class="item-actions">
              <RouterLink
                class="item-link"
                :to="{ name: 'area', params: { sa2_code: code } }"
                @click="$emit('close')"
              >Open</RouterLink>
              <button
                type="button"
                class="item-remove"
                :aria-label="`Remove ${labelFor(code)} from shortlist`"
                @click="shortlist.remove(code)"
              >Remove</button>
            </div>
          </li>
        </ul>

        <div v-else class="empty">
          <p class="empty-head">Nothing in your shortlist yet.</p>
          <p class="empty-body">
            Open a suburb's dashboard and tap "Add to shortlist" to start
            comparing.
          </p>
        </div>

        <footer class="drawer-foot">
          <RouterLink
            class="btn-primary"
            :class="{ 'is-disabled': !shortlist.canCompare.value }"
            :to="shortlist.canCompare.value ? { name: 'compare' } : ''"
            :aria-disabled="!shortlist.canCompare.value"
            @click="onCompareClick"
          >
            Compare {{ shortlist.count.value }} {{ shortlist.count.value === 1 ? 'area' : 'areas' }}
          </RouterLink>
          <button
            v-if="shortlist.count.value > 0"
            type="button"
            class="btn-text"
            @click="shortlist.clear()"
          >Clear shortlist</button>
        </footer>
      </aside>
    </Transition>
  </Teleport>
</template>

<script setup>
import { watch } from 'vue';
import { RouterLink } from 'vue-router';
import { useShortlist } from '../composables/useShortlist';
import api from '../services/api';

const props = defineProps({
  open: { type: Boolean, default: false },
  // Optional supplemental names from the parent (e.g. the navbar
  // forwarding the currently-viewed area). Merged on top of the
  // shortlist's own cached names.
  names: { type: Object, default: () => ({}) },
});

const emit = defineEmits(['close']);

const shortlist = useShortlist();

function labelFor(code) {
  return props.names[code] || shortlist.getName(code) || 'Loading…';
}

function onCompareClick(e) {
  if (!shortlist.canCompare.value) {
    e.preventDefault();
    return;
  }
  emit('close');
}

// Fill in any missing suburb names when the drawer opens so users
// who landed via a shared /compare?codes=... link (or whose
// shortlist predates this fix) never see a bare code.
async function fillMissingNames() {
  const missing = shortlist.codes.value.filter(
    (code) => !shortlist.getName(code) && !props.names[code]
  );
  if (missing.length === 0) return;
  await Promise.all(
    missing.map(async (code) => {
      try {
        const area = await api.getArea(code);
        if (area?.sa2_name) shortlist.setName(code, area.sa2_name);
      } catch {
        // Silent: drawer falls back to "Loading…" then the user can
        // remove the entry if they want.
      }
    })
  );
}

// Lock body scroll while the drawer is open, and resolve missing
// names the first time it opens.
watch(() => props.open, (isOpen) => {
  if (typeof document === 'undefined') return;
  document.body.style.overflow = isOpen ? 'hidden' : '';
  if (isOpen) fillMissingNames();
});
</script>

<style scoped>
.backdrop {
  position: fixed;
  inset: 0;
  background: rgba(24,20,16,0.45);
  z-index: 200;
}
.drawer {
  position: fixed;
  top: 0;
  right: 0;
  bottom: 0;
  width: min(420px, 100vw);
  background: #FFFFFF;
  border-left: 2px solid #181410;
  box-shadow: -8px 0 24px rgba(24,20,16,0.12);
  display: flex;
  flex-direction: column;
  z-index: 201;
  font-family: 'Source Sans 3', system-ui, sans-serif;
  /* Stop wheel/touch scroll in the drawer from chaining to the
     background page once it bottoms out. */
  overscroll-behavior: contain;
}

.drawer-head {
  display: flex;
  align-items: center;
  justify-content: space-between;
  padding: 18px 22px 10px;
  border-bottom: 1px solid #E0DAD4;
}
.drawer-title {
  font-family: 'Bitter', Georgia, serif;
  font-weight: 800;
  font-size: 1.25rem;
  margin: 0;
  letter-spacing: -0.01em;
}
.close-btn {
  background: none;
  border: none;
  cursor: pointer;
  width: 44px;
  height: 44px;
  font-size: 1.75rem;
  line-height: 1;
  color: #181410;
  border-radius: 4px;
}
.close-btn:hover { background: #F2EDE7; color: #BE3B1C; }
.close-btn:focus-visible { outline: 3px solid #BE3B1C; outline-offset: 2px; }

.drawer-sub {
  margin: 0;
  padding: 8px 22px 16px;
  color: #706B67;
  font-size: 0.9rem;
  border-bottom: 1px solid #E0DAD4;
}

.list {
  list-style: none;
  margin: 0;
  padding: 0;
  overflow-y: auto;
  flex: 1;
}
.list-item {
  display: flex;
  align-items: center;
  justify-content: space-between;
  gap: 12px;
  padding: 14px 22px;
  border-bottom: 1px solid #F2EDE7;
}
.item-name {
  margin: 0;
  font-weight: 700;
  font-size: 0.98rem;
  color: #181410;
}
.item-actions { display: flex; gap: 8px; }
.item-link,
.item-remove {
  font-size: 0.82rem;
  font-weight: 600;
  padding: 8px 12px;
  border-radius: 4px;
  min-height: 40px;
  text-decoration: none;
  cursor: pointer;
  display: inline-flex;
  align-items: center;
}
.item-link {
  background: #FFFFFF;
  color: #181410;
  border: 1px solid #181410;
}
.item-link:hover { background: #F2EDE7; color: #BE3B1C; border-color: #BE3B1C; }
.item-remove {
  background: none;
  color: #98300F;
  border: 1px solid transparent;
}
.item-remove:hover { background: #FBEAEA; }
.item-link:focus-visible,
.item-remove:focus-visible {
  outline: 3px solid #BE3B1C;
  outline-offset: 2px;
}

.empty {
  flex: 1;
  display: flex;
  flex-direction: column;
  justify-content: center;
  padding: 32px 22px;
  text-align: center;
}
.empty-head { font-weight: 700; margin: 0 0 6px; }
.empty-body { color: #706B67; margin: 0; line-height: 1.5; }

.drawer-foot {
  padding: 14px 22px 18px;
  border-top: 1px solid #E0DAD4;
  display: flex;
  flex-direction: column;
  gap: 8px;
}
.btn-primary {
  display: inline-flex;
  align-items: center;
  justify-content: center;
  background: #BE3B1C;
  color: #FFFFFF;
  text-decoration: none;
  font-weight: 700;
  font-size: 0.95rem;
  padding: 14px 18px;
  border-radius: 4px;
  border: 2px solid #BE3B1C;
  min-height: 48px;
}
.btn-primary:hover:not(.is-disabled) { background: #98300F; border-color: #98300F; }
.btn-primary.is-disabled {
  background: #E0DAD4;
  border-color: #E0DAD4;
  color: #706B67;
  cursor: not-allowed;
  pointer-events: none;
}
.btn-primary:focus-visible { outline: 3px solid #181410; outline-offset: 2px; }

.btn-text {
  background: none;
  border: 1px solid #E0DAD4;
  color: #706B67;
  font-size: 0.85rem;
  font-weight: 600;
  padding: 10px 14px;
  border-radius: 4px;
  cursor: pointer;
  min-height: 40px;
}
.btn-text:hover { color: #BE3B1C; border-color: #BE3B1C; }
.btn-text:focus-visible { outline: 3px solid #BE3B1C; outline-offset: 2px; }

/* Transitions */
.drawer-slide-enter-active { transition: transform 0.25s cubic-bezier(0.22,1,0.36,1); }
.drawer-slide-leave-active { transition: transform 0.2s ease; }
.drawer-slide-enter-from   { transform: translateX(100%); }
.drawer-slide-leave-to     { transform: translateX(100%); }

.drawer-fade-enter-active  { transition: opacity 0.18s ease; }
.drawer-fade-leave-active  { transition: opacity 0.14s ease; }
.drawer-fade-enter-from    { opacity: 0; }
.drawer-fade-leave-to      { opacity: 0; }

@media (prefers-reduced-motion: reduce) {
  .drawer-slide-enter-active,
  .drawer-slide-leave-active,
  .drawer-fade-enter-active,
  .drawer-fade-leave-active { transition: none; }
}
</style>
