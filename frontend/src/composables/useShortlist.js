import { ref, computed } from 'vue';

// Module-level state so every component that imports useShortlist sees the
// same list. The shortlist underpins Compare (Epic 3.1): a user adds 2-4
// SA2s from any area dashboard or search result, the drawer surfaces the
// running list across pages, and the comparison view consumes it.

const STORAGE_KEY  = 'sw.shortlist';
const MAX_CODES    = 4;
const SA2_CODE_RE  = /^\d{9}$/;

function loadInitial() {
  try {
    const raw = JSON.parse(localStorage.getItem(STORAGE_KEY) || '[]');
    if (!Array.isArray(raw)) return [];
    return raw.filter(c => typeof c === 'string' && SA2_CODE_RE.test(c)).slice(0, MAX_CODES);
  } catch {
    return [];
  }
}

function persist(value) {
  try { localStorage.setItem(STORAGE_KEY, JSON.stringify(value)); }
  catch { /* private mode - in-memory still works for the session */ }
}

const codes = ref(loadInitial());

export function useShortlist() {
  const count  = computed(() => codes.value.length);
  const isFull = computed(() => codes.value.length >= MAX_CODES);
  const canCompare = computed(() => codes.value.length >= 2);

  function has(code) {
    return codes.value.includes(code);
  }

  function add(code) {
    if (!SA2_CODE_RE.test(code)) return false;
    if (has(code))               return true;
    if (isFull.value)            return false;
    codes.value = [...codes.value, code];
    persist(codes.value);
    return true;
  }

  function remove(code) {
    if (!has(code)) return;
    codes.value = codes.value.filter(c => c !== code);
    persist(codes.value);
  }

  function clear() {
    codes.value = [];
    persist(codes.value);
  }

  // Returns the new membership state so a button can announce
  // "Added to shortlist" vs "Removed from shortlist" to a screen reader.
  function toggle(code) {
    if (has(code)) {
      remove(code);
      return false;
    }
    return add(code);
  }

  return {
    codes,
    count,
    isFull,
    canCompare,
    has,
    add,
    remove,
    clear,
    toggle,
    MAX_CODES,
  };
}
