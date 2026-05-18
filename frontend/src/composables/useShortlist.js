import { ref, computed } from 'vue';

// Module-level state so every component that imports useShortlist sees the
// same list. The shortlist underpins Compare: a user adds 2-4 SA2s from
// any area dashboard or search result, the drawer surfaces the running
// list across pages, and the comparison view consumes it.
//
// Names are stored alongside the codes (and persisted to a separate
// localStorage key) so the drawer can show "Clayton" not "SA2 211031491"
// even when the user opens it from a page that hasn't loaded that area's
// data. Missing names are filled in by the drawer on open via a small
// /api/area call.

const STORAGE_CODES_KEY  = 'sw.shortlist';
const STORAGE_NAMES_KEY  = 'sw.shortlist.names';
const MAX_CODES    = 4;
const SA2_CODE_RE  = /^\d{9}$/;

function loadInitialCodes() {
  try {
    const raw = JSON.parse(localStorage.getItem(STORAGE_CODES_KEY) || '[]');
    if (!Array.isArray(raw)) return [];
    return raw.filter(c => typeof c === 'string' && SA2_CODE_RE.test(c)).slice(0, MAX_CODES);
  } catch {
    return [];
  }
}

function loadInitialNames() {
  try {
    const raw = JSON.parse(localStorage.getItem(STORAGE_NAMES_KEY) || '{}');
    if (!raw || typeof raw !== 'object' || Array.isArray(raw)) return {};
    const clean = {};
    for (const [k, v] of Object.entries(raw)) {
      if (SA2_CODE_RE.test(k) && typeof v === 'string' && v.length) clean[k] = v;
    }
    return clean;
  } catch {
    return {};
  }
}

function persistCodes(value) {
  try { localStorage.setItem(STORAGE_CODES_KEY, JSON.stringify(value)); }
  catch { /* private mode - in-memory still works for the session */ }
}

function persistNames(value) {
  try { localStorage.setItem(STORAGE_NAMES_KEY, JSON.stringify(value)); }
  catch { /* same */ }
}

const codes = ref(loadInitialCodes());
const names = ref(loadInitialNames());

export function useShortlist() {
  const count  = computed(() => codes.value.length);
  const isFull = computed(() => codes.value.length >= MAX_CODES);
  const canCompare = computed(() => codes.value.length >= 2);

  function has(code) {
    return codes.value.includes(code);
  }

  function add(code, name = '') {
    if (!SA2_CODE_RE.test(code)) return false;
    if (isFull.value && !has(code)) return false;
    if (!has(code)) {
      codes.value = [...codes.value, code];
      persistCodes(codes.value);
    }
    if (name) setName(code, name);
    return true;
  }

  function remove(code) {
    if (!has(code)) return;
    codes.value = codes.value.filter(c => c !== code);
    persistCodes(codes.value);
    // Drop the cached name too — it's tied to the membership.
    if (names.value[code]) {
      const next = { ...names.value };
      delete next[code];
      names.value = next;
      persistNames(names.value);
    }
  }

  function clear() {
    codes.value = [];
    persistCodes(codes.value);
    names.value = {};
    persistNames(names.value);
  }

  // Returns the new membership state so a button can announce
  // "Added to shortlist" vs "Removed from shortlist" to a screen reader.
  function toggle(code, name = '') {
    if (has(code)) {
      remove(code);
      return false;
    }
    return add(code, name);
  }

  function setName(code, name) {
    if (!SA2_CODE_RE.test(code) || !name) return;
    if (names.value[code] === name) return;
    names.value = { ...names.value, [code]: name };
    persistNames(names.value);
  }

  function getName(code) {
    return names.value[code] || '';
  }

  return {
    codes,
    names,
    count,
    isFull,
    canCompare,
    has,
    add,
    remove,
    clear,
    toggle,
    setName,
    getName,
    MAX_CODES,
  };
}
