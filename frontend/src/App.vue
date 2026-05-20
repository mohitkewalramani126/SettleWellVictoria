<template>
  <PasswordGate>
    <RouterView />
    <BackToTop />
  </PasswordGate>
</template>

<script setup>
import { RouterView } from 'vue-router';
import PasswordGate from './components/PasswordGate.vue';
import BackToTop from './components/BackToTop.vue';
</script>
