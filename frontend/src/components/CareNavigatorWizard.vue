<!--
  Epic 2.5 - Care Navigator Wizard
  Plays Shunda's branching question flow against the JSON config from
  /api/care-navigator/questions. Walks the tree client-side; only
  emits 'complete' (with the matched outcome tag) when the user lands
  on an outcome.
-->
<template>
  <section class="wizard" aria-label="Care navigator wizard">

    <!-- Progress -->
    <div class="progress" v-if="currentQuestion" aria-hidden="true">
      <span
        v-for="(step, i) in stepIndicators"
        :key="i"
        class="progress-step"
        :class="step.state"
      ></span>
    </div>

    <!-- Question -->
    <div v-if="currentQuestion" class="step">
      <p class="step-meta">Question {{ history.length + 1 }}</p>
      <h2 class="prompt">{{ currentQuestion.prompt }}</h2>

      <ul class="options" role="list">
        <li
          v-for="opt in currentQuestion.options"
          :key="opt.id"
        >
          <button
            type="button"
            class="option"
            @click="pick(opt)"
          >
            <span class="opt-label">{{ opt.label }}</span>
            <span class="opt-arrow" aria-hidden="true">→</span>
          </button>
        </li>
      </ul>

      <button
        v-if="history.length > 0"
        type="button"
        class="back-link"
        @click="back"
      >← Previous question</button>
    </div>

    <!-- Empty state (no config yet) -->
    <div v-else-if="!ready" class="loading" aria-live="polite">
      <p>Loading questions…</p>
    </div>

    <div v-else-if="error" class="error" role="alert">
      <p class="err-head">Could not load the wizard</p>
      <p>{{ error }}</p>
    </div>

  </section>
</template>

<script setup>
import { computed, onMounted, ref } from 'vue';
import api from '../services/api';

const emit = defineEmits(['complete']);

const config       = ref(null);
const ready        = ref(false);
const error        = ref(null);
const currentId    = ref(null);
const history      = ref([]);   // [{ question_id, option_id }]

const currentQuestion = computed(() => {
  if (!config.value || !currentId.value) return null;
  return config.value.questions.find(q => q.id === currentId.value) || null;
});

// Approximate progress: max depth in the tree is 2 (q1 -> q2 or q3).
// Render dots so the user has a sense of where they are.
const stepIndicators = computed(() => {
  const total = 2;
  return Array.from({ length: total }, (_, i) => {
    if (i < history.value.length) return { state: 'done' };
    if (i === history.value.length) return { state: 'current' };
    return { state: 'pending' };
  });
});

onMounted(async () => {
  try {
    config.value = await api.getCareQuestions();
    currentId.value = config.value.start_question_id;
    ready.value = true;
  } catch (err) {
    error.value = err.message;
    ready.value = true;
  }
});

function pick(option) {
  history.value.push({ question_id: currentId.value, option_id: option.id });
  if (option.outcome_tag) {
    // Reached an outcome - hand back to the parent view.
    emit('complete', {
      outcome_tag: option.outcome_tag,
      answers: Object.fromEntries(history.value.map(h => [h.question_id, h.option_id])),
    });
  } else if (option.next_question_id) {
    currentId.value = option.next_question_id;
  }
}

function back() {
  if (history.value.length === 0) return;
  const popped = history.value.pop();
  // history holds completed questions, so the popped entry's question_id
  // is the one to put the user back on (un-answering it).
  currentId.value = popped.question_id;
}

defineExpose({
  reset() {
    history.value = [];
    currentId.value = config.value?.start_question_id || null;
  },
});
</script>

<style scoped>
.wizard {
  background: #FFFFFF;
  border: 1px solid #E0DAD4;
  border-radius: 6px;
  padding: 32px;
  font-family: 'Source Sans 3', system-ui, sans-serif;
  color: #181410;
}

.progress {
  display: flex;
  gap: 6px;
  margin-bottom: 20px;
}
.progress-step {
  flex: 1;
  height: 4px;
  background: #E0DAD4;
  border-radius: 2px;
  transition: background 0.2s;
}
.progress-step.current { background: #BE3B1C; }
.progress-step.done    { background: #181410; }

.step-meta {
  font-size: 0.78rem;
  text-transform: uppercase;
  letter-spacing: 0.1em;
  color: #706B67;
  font-weight: 700;
  margin: 0 0 8px;
}
.prompt {
  font-family: 'Bitter', Georgia, serif;
  font-size: clamp(1.3rem, 3vw, 1.7rem);
  font-weight: 800;
  margin: 0 0 24px;
  letter-spacing: -0.01em;
  line-height: 1.3;
}

.options {
  list-style: none;
  padding: 0;
  margin: 0;
  display: flex;
  flex-direction: column;
  gap: 10px;
}
.option {
  width: 100%;
  display: flex;
  justify-content: space-between;
  align-items: center;
  gap: 16px;
  background: #FAFAF8;
  border: 2px solid #E0DAD4;
  border-radius: 6px;
  padding: 18px 22px;
  font-family: 'Source Sans 3', sans-serif;
  font-size: 1.05rem;
  font-weight: 600;
  text-align: left;
  color: #181410;
  cursor: pointer;
  min-height: 60px;
  transition: border-color 0.14s, background 0.14s, transform 0.14s;
}
.option:hover {
  border-color: #181410;
  background: #FFFFFF;
}
.option:focus-visible {
  outline: 3px solid #BE3B1C;
  outline-offset: 2px;
}
.option:active { transform: translateY(1px); }
.opt-arrow {
  font-size: 1.3rem;
  color: #706B67;
  transition: color 0.14s, transform 0.14s;
}
.option:hover .opt-arrow {
  color: #BE3B1C;
  transform: translateX(4px);
}

.back-link {
  background: none;
  border: 0;
  margin-top: 18px;
  padding: 8px 4px;
  color: #706B67;
  font-family: 'Source Sans 3', sans-serif;
  font-size: 0.92rem;
  font-weight: 600;
  cursor: pointer;
  text-align: left;
}
.back-link:hover { color: #BE3B1C; }

.loading, .error {
  text-align: center;
  padding: 24px 0;
  color: #706B67;
}
.err-head {
  font-family: 'Bitter', Georgia, serif;
  font-weight: 700;
  color: #181410;
  margin: 0 0 6px;
}

@media (max-width: 640px) {
  .wizard { padding: 22px 18px; }
  .option { padding: 16px 18px; font-size: 1rem; }
}
</style>
