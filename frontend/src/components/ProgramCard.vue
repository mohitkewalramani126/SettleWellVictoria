<!--
  One renter-support program in the result list (Epic 3.3).
  Shows provider, type tag, why-it-applies sentence, optional weekly
  estimate (Commonwealth Rent Assistance), apply link and phone.
-->
<template>
  <article class="card" :data-type="program.program_type">
    <header class="card-head">
      <div class="card-meta">
        <p class="card-provider">{{ program.provider || 'Provider unknown' }}</p>
        <h3 class="card-name">{{ program.program_name }}</h3>
      </div>
      <span class="type-pill">{{ typeLabel }}</span>
    </header>

    <p v-if="program.estimated_amount_weekly != null" class="amount">
      <span class="amount-value">${{ formatMoney(program.estimated_amount_weekly) }}</span>
      <span class="amount-unit">/ week estimated</span>
    </p>

    <p v-if="program.why_eligible" class="why">
      <span class="why-label">Why this might apply:</span>
      {{ program.why_eligible }}
    </p>

    <p v-if="program.description" class="desc">{{ truncated }}</p>

    <footer class="card-foot">
      <a
        v-if="program.apply_url"
        class="apply-link"
        :href="program.apply_url"
        target="_blank"
        rel="noopener noreferrer"
      >Apply or read more →</a>
      <p v-if="program.contact_phone" class="phone">
        <span class="phone-label">Phone:</span>
        <a :href="`tel:${phoneHref}`" class="phone-link">{{ program.contact_phone }}</a>
      </p>
    </footer>
  </article>
</template>

<script setup>
import { computed } from 'vue';

const props = defineProps({
  program: { type: Object, required: true },
});

const TYPE_LABELS = {
  financial: 'Financial help',
  housing:   'Housing access',
  legal:     'Legal support',
  social:    'Support service',
};

const typeLabel = computed(() =>
  TYPE_LABELS[props.program.program_type] || props.program.program_type
);

const truncated = computed(() => {
  const desc = props.program.description || '';
  return desc.length > 280 ? desc.slice(0, 277) + '…' : desc;
});

const phoneHref = computed(() =>
  String(props.program.contact_phone || '').replace(/[^\d+]/g, '')
);

function formatMoney(v) {
  const n = parseFloat(v);
  if (!Number.isFinite(n)) return '0';
  return n.toFixed(2).replace(/\.00$/, '');
}
</script>

<style scoped>
.card {
  background: #FFFFFF;
  border: 2px solid #181410;
  border-radius: 6px;
  box-shadow: 4px 4px 0 #181410;
  padding: 20px 22px;
  display: flex;
  flex-direction: column;
  gap: 14px;
}

.card-head {
  display: flex;
  align-items: flex-start;
  justify-content: space-between;
  gap: 12px;
}
.card-provider {
  margin: 0;
  font-size: 0.78rem;
  font-weight: 700;
  color: #706B67;
  text-transform: uppercase;
  letter-spacing: 0.08em;
}
.card-name {
  margin: 4px 0 0;
  font-family: 'Bitter', Georgia, serif;
  font-size: 1.2rem;
  font-weight: 800;
  letter-spacing: -0.01em;
  color: #181410;
  line-height: 1.3;
}

.type-pill {
  display: inline-flex;
  align-items: center;
  font-size: 0.72rem;
  font-weight: 700;
  text-transform: uppercase;
  letter-spacing: 0.06em;
  padding: 6px 10px;
  border-radius: 3px;
  background: #F2EDE7;
  color: #181410;
  white-space: nowrap;
  border-left: 4px solid #BE3B1C;
}
.card[data-type="financial"] .type-pill { border-left-color: #2B5420; }
.card[data-type="housing"]   .type-pill { border-left-color: #2D4B8E; }
.card[data-type="legal"]     .type-pill { border-left-color: #7A2C1E; }
.card[data-type="social"]    .type-pill { border-left-color: #A05010; }

.amount {
  margin: 0;
  padding: 10px 14px;
  background: #EEF5EA;
  border-left: 4px solid #2B5420;
  border-radius: 0 4px 4px 0;
  display: flex;
  align-items: baseline;
  gap: 8px;
}
.amount-value {
  font-family: 'Bitter', Georgia, serif;
  font-size: 1.6rem;
  font-weight: 900;
  color: #2B5420;
  font-variant-numeric: tabular-nums;
  letter-spacing: -0.01em;
}
.amount-unit {
  font-size: 0.88rem;
  color: #2B5420;
  font-weight: 600;
}

.why {
  margin: 0;
  font-size: 0.95rem;
  line-height: 1.55;
  color: #181410;
}
.why-label {
  font-weight: 700;
  color: #706B67;
  margin-right: 4px;
}

.desc {
  margin: 0;
  font-size: 0.9rem;
  color: #706B67;
  line-height: 1.6;
}

.card-foot {
  display: flex;
  flex-wrap: wrap;
  gap: 8px 18px;
  align-items: center;
  border-top: 1px solid #E0DAD4;
  padding-top: 12px;
  margin-top: 4px;
}
.apply-link {
  font-weight: 700;
  font-size: 0.92rem;
  color: #BE3B1C;
  text-decoration: none;
  letter-spacing: 0.02em;
}
.apply-link:hover { text-decoration: underline; color: #98300F; }
.apply-link:focus-visible {
  outline: 3px solid #BE3B1C;
  outline-offset: 2px;
}

.phone {
  margin: 0;
  font-size: 0.88rem;
  color: #181410;
}
.phone-label { color: #706B67; margin-right: 4px; }
.phone-link {
  font-weight: 700;
  color: #181410;
  text-decoration: none;
  font-variant-numeric: tabular-nums;
}
.phone-link:hover { color: #BE3B1C; text-decoration: underline; }

@media (max-width: 540px) {
  .card-head { flex-direction: column; }
  .type-pill { align-self: flex-start; }
}
</style>
