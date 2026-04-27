<!--
  Reusable shimmer skeleton. Composed from a single primitive so each
  view can build its own matching loading shape (panel, list, gauge etc).
  Decorative by default - the loading state's parent should still expose
  an aria-live status for screen readers.
-->
<template>
  <span
    class="skeleton"
    :class="{ 'skeleton-circle': circle }"
    :style="{
      width,
      height,
      borderRadius: circle ? '50%' : rounded,
    }"
    aria-hidden="true"
  ></span>
</template>

<script setup>
defineProps({
  width:   { type: String, default: '100%' },
  height:  { type: String, default: '14px' },
  rounded: { type: String, default: '4px' },
  circle:  { type: Boolean, default: false },
});
</script>

<style scoped>
.skeleton {
  display: block;
  background: linear-gradient(
    90deg,
    #F2EDE7 0%,
    #EAE3DC 50%,
    #F2EDE7 100%
  );
  background-size: 200% 100%;
  animation: skel-shimmer 1.6s ease-in-out infinite;
}

@keyframes skel-shimmer {
  0%   { background-position: 200% 0; }
  100% { background-position: -200% 0; }
}

@media (prefers-reduced-motion: reduce) {
  .skeleton {
    animation: none;
    background: #EAE3DC;
  }
}
</style>
