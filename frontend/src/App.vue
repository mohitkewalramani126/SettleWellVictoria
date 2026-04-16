<template>
  <PasswordGate>
    <RouterView />
  </PasswordGate>
</template>

<script setup>
import { RouterView } from 'vue-router';
import PasswordGate from './components/PasswordGate.vue';
</script>
