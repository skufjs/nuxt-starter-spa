<script setup lang="ts">
const { appTitle } = useRuntimeConfig().public;
useSeoMeta({ title: appTitle });

// Когда страница создана. По этому времени видно, как работает режим
const createdAt = useState('home-created', () => new Date().toISOString());
</script>

<template>
  <main>
    <h1>{{ appTitle }}</h1>
    <p>Страница создана: {{ createdAt }}</p>
    <p>SPA: время меняется при каждой загрузке, его ставит браузер.</p>
  </main>
</template>
