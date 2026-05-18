<!--
  "Where to next?" row mounted at the bottom of every view's main
  content. Each view passes 2-3 contextual links so the page never
  dead-ends - the user always has at least one obvious next move.
-->
<template>
  <section v-if="links.length" class="next-steps" :aria-label="title">
    <p class="next-title">{{ title }}</p>
    <div class="next-grid">
      <RouterLink
        v-for="link in routerLinks"
        :key="link.label"
        :to="link.to"
        class="next-card"
        :data-accent="link.accent || 'default'"
        :aria-label="link.body ? `${link.label}: ${link.body}` : link.label"
      >
        <span v-if="link.icon" class="next-icon" aria-hidden="true">{{ link.icon }}</span>
        <span class="next-text">
          <span class="next-label">{{ link.label }}</span>
          <span v-if="link.body" class="next-body">{{ link.body }}</span>
        </span>
        <span class="next-arrow" aria-hidden="true">→</span>
      </RouterLink>

      <a
        v-for="link in plainLinks"
        :key="link.label"
        :href="link.href"
        :target="link.external ? '_blank' : null"
        :rel="link.external ? 'noopener noreferrer' : null"
        class="next-card"
        :data-accent="link.accent || 'default'"
        :aria-label="link.body ? `${link.label}: ${link.body}` : link.label"
      >
        <span v-if="link.icon" class="next-icon" aria-hidden="true">{{ link.icon }}</span>
        <span class="next-text">
          <span class="next-label">{{ link.label }}</span>
          <span v-if="link.body" class="next-body">{{ link.body }}</span>
        </span>
        <span class="next-arrow" aria-hidden="true">→</span>
      </a>
    </div>
  </section>
</template>

<script setup>
import { computed } from 'vue';
import { RouterLink } from 'vue-router';

const props = defineProps({
  title: { type: String, default: 'Where to next?' },
  // Each link: { label, body?, icon?, accent?, to? | href?, external? }
  // `to` produces a RouterLink; `href` produces a plain <a>.
  links: { type: Array, default: () => [] },
});

const routerLinks = computed(() => props.links.filter(l => l && l.to));
const plainLinks  = computed(() => props.links.filter(l => l && !l.to && l.href));
</script>

<style scoped>
.next-steps {
  background: #FFFFFF;
  border-top: 2px solid #181410;
  border-bottom: 1px solid #E0DAD4;
  padding: 28px 24px;
  margin-top: 32px;
  border-radius: 6px;
}
.next-title {
  margin: 0 0 14px;
  font-family: 'Source Sans 3', system-ui, sans-serif;
  font-size: 0.78rem;
  font-weight: 700;
  color: #706B67;
  text-transform: uppercase;
  letter-spacing: 0.1em;
}
.next-grid {
  display: grid;
  grid-template-columns: repeat(auto-fit, minmax(220px, 1fr));
  gap: 10px;
}
.next-card {
  --accent: #BE3B1C;
  display: flex;
  align-items: center;
  gap: 12px;
  padding: 14px 16px;
  background: #FAFAF8;
  border: 1.5px solid #E0DAD4;
  border-left: 4px solid var(--accent);
  border-radius: 4px;
  text-decoration: none;
  color: #181410;
  min-height: 64px;
  transition: background 0.14s, border-color 0.14s, transform 0.14s;
}
.next-card[data-accent="blue"]    { --accent: #2D4B8E; }
.next-card[data-accent="green"]   { --accent: #2B5420; }
.next-card[data-accent="amber"]   { --accent: #A05010; }
.next-card[data-accent="brown"]   { --accent: #5C4030; }
.next-card[data-accent="teal"]    { --accent: #1A5748; }
.next-card[data-accent="rust"]    { --accent: #BE3B1C; }
.next-card:hover {
  background: #FFFFFF;
  border-color: var(--accent);
  transform: translateX(2px);
}
.next-card:focus-visible {
  outline: 3px solid var(--accent);
  outline-offset: 2px;
}

.next-icon {
  display: inline-flex;
  align-items: center;
  justify-content: center;
  width: 32px;
  height: 32px;
  background: #FFFFFF;
  border: 1px solid var(--accent);
  border-radius: 4px;
  color: var(--accent);
  font-size: 1.05rem;
  flex-shrink: 0;
}
.next-text {
  display: flex;
  flex-direction: column;
  gap: 2px;
  flex: 1;
  min-width: 0;
}
.next-label {
  font-weight: 700;
  font-size: 0.95rem;
}
.next-body {
  font-size: 0.82rem;
  color: #706B67;
  line-height: 1.4;
}
.next-arrow {
  color: var(--accent);
  font-weight: 700;
  font-size: 1rem;
  transition: transform 0.14s ease;
  flex-shrink: 0;
}
.next-card:hover .next-arrow { transform: translateX(3px); }

@media (max-width: 540px) {
  .next-grid { grid-template-columns: 1fr; }
}
</style>
