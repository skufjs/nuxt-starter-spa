// https://nuxt.com/docs/api/configuration/nuxt-config
export default defineNuxtConfig({
  compatibilityDate: '2026-12-01',
  devtools: { enabled: true },

  // Режим SPA: страницы рисует браузер. Это главная строка заготовки
  ssr: false,

  runtimeConfig: {
    // Видны в браузере: секреты сюда не кладите
    public: {
      appTitle: '', // NUXT_PUBLIC_APP_TITLE
      apiBase: '', // NUXT_PUBLIC_API_BASE
    },
  },

  vite: {
    server: {
      // Docker на Mac не всегда передаёт событие об изменении файла, поэтому опрос
      watch: { usePolling: true, interval: 500 },
    },
  },
});
