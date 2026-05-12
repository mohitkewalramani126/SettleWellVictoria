import { ref, computed } from 'vue'

const KEY = 'settlewell.shortlist'
const MAX = 4

const items = ref(load())

function load() {
  try {
    return JSON.parse(localStorage.getItem(KEY) || '[]')
  } catch {
    return []
  }
}

function save() {
  localStorage.setItem(KEY, JSON.stringify(items.value))
}

function add(code, name) {
  if (items.value.find(i => i.code === code)) return
  if (items.value.length >= MAX) return
  items.value = [...items.value, { code, name }]
  save()
}

function remove(code) {
  items.value = items.value.filter(i => i.code !== code)
  save()
}

function clear() {
  items.value = []
  localStorage.removeItem(KEY)
}

function isInShortlist(code) {
  return items.value.some(i => i.code === code)
}

const codes = computed(() => items.value.map(i => i.code))

export function useShortlist() {
  return { items, codes, add, remove, clear, isInShortlist, MAX }
}