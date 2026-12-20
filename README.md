# Nuxt Boilerplate — SPA (Nuxt 3 + Node.js dev-server + Nginx production)

Этот репозиторий — **boilerplate** для развёртывания Nuxt 3 в режиме **SPA (Single Page Application, `ssr: false`)** в Docker. Проект рассчитан на скаффолдер `npx nuxi@latest init`. Сделан по образу и подобию `vue-starter-vite`: та же структура `docker/`, те же имена compose-файлов и единый «язык команд» через `Makefile`.

> **Что такое SPA в Nuxt?** При `ssr: false` сервер отдаёт почти пустой `index.html` + JS-бандл. HTML «оживает» **в браузере пользователя** после загрузки JS. По сути это классическое Vue-приложение, только с файловым роутингом, авто-импортами и DX от Nuxt. Node-рантайм в проде не нужен.

## 👨‍👩‍👧‍👦 Семейство Nuxt-стартеров

| Стартер | Режим | Что в проде | Когда брать |
|---|---|---|---|
| **`nuxt-starter-spa` (этот)** | SPA (`ssr: false`) | **Nginx + статика** | Приложения «за логином» без SEO (админки, дашборды, CRM) |
| `nuxt-starter-ssg` | SSG (`nuxt generate`) | Nginx + статика | Блоги, документация, лендинги, портфолио |
| `nuxt-starter-ssr` | SSR (по умолчанию) | Node-контейнер (+ Nginx proxy) | Динамика + SEO (e-commerce, новости) |
| `nuxt-starter-hybrid` | Hybrid (`routeRules`) | Node-контейнер (+ Nginx proxy) | Сложные сайты: часть SSG, часть SSR/SPA |

**Инфраструктурно SPA и SSG — один мир (Nginx + статика).** Главное отличие: в SPA контент рендерится **в браузере** (плохой SEO, но простой деплой и удобно для приложений «за логином»), а в SSG HTML генерируется **на этапе сборки** (идеальный SEO).

## 🚀 Основные возможности

*   **Современный стек:**
    *   **Node.js 24 (Alpine)** — dev-сервер Nuxt с поддержкой **Hot Module Replacement (HMR)** на порту `3000`.
    *   **Nginx 1.29 (Alpine)** — отдача сгенерированной SPA-статики (`.output/public/`) в production.
*   **Разделение окружений:** готовые конфигурации для **Development** (монтирование кода + HMR) и **Production** (multi-stage сборка, иммутабельный образ со статикой внутри).
*   **SPA-ready:** конфиг Nginx с поддержкой клиентского роутинга (`try_files $uri $uri/ /index.html`), gzip и кешированием хешированных ассетов `/_nuxt/`.
*   **Makefile** — автоматизация всех рутинных операций (установка, запуск, логи, npm-команды).

## 🤔 Нужен ли Nginx? (Node vs Nginx)

Короткий ответ: **в development — нет, в production — да.**

*   **Development:** используется встроенный dev-сервер **Nuxt** (на Node, Nitro). Он даёт HMR и удобную отладку.
*   **Production:** dev-сервер Nuxt использовать **нельзя**. При SPA команда `npm run generate` (с `ssr: false`) создаёт статику в `.output/public/`, которую отдаёт **Nginx**. Node-рантайм в проде **не запускается**.

## 📂 Структура проекта

*   `docker/` — Dockerfiles и конфигурационные файлы для Node и Nginx.
*   `docker-compose.yml` — Базовая конфигурация и разработка (Nuxt HMR).
*   `docker-compose.prod.yml` — Прод-конфигурация (для деплоя, без проброса портов).
*   `docker-compose.prod.local.yml` — Локальный запуск production-сборки.
*   `Makefile` — Главный пульт управления проектом.

## 🛠 Быстрый старт (Development)

1.  Создайте Nuxt-проект (или используйте существующий):
    ```bash
    npx nuxi@latest init my-nuxt-app
    cd my-nuxt-app
    ```
2.  Скопируйте в корень проекта содержимое boilerplate (папку `docker/`, compose-файлы, `Makefile`, `.dockerignore`, `.env.docker`, `.env.production.example`).
3.  Создайте `.env`:
    ```bash
    cp .env.docker .env
    ```
4.  Запустите полную инициализацию:
    ```bash
    make setup
    ```

## ⚙️ Нюанс конфигурации SPA (`nuxt.config.ts`)

**Обязательно** отключите SSR — это и есть определяющая характеристика стартера:

```typescript
// nuxt.config.ts
export default defineNuxtConfig({
  ssr: false, // ← ключевая строка: рендеринг полностью на клиенте
})
```

Production-статика собирается командой `npm run generate` (см. `make npm-generate`) — при `ssr: false` она даёт SPA-бандл с `index.html`.

## 💻 Основные команды (Makefile)

*   `make up` — Запустить проект в dev-режиме (Nuxt HMR на порту `3000`).
*   `make up-prod` — Запустить production-сборку локально (Nginx на порту `8060`).
*   `make down` — Остановить контейнеры.
*   `make setup` — Полная инициализация проекта.
*   `make npm-add PACKAGE=@pinia/nuxt` — Установить npm-пакет в контейнере.
*   `make npm-generate` — Сгенерировать SPA-статику (`.output/public/`).
*   `make shell-node` — Войти в консоль Node-контейнера.
*   `make info` — Показать информацию о портах и сервисах.
*   `make logs` — Просмотр логов всех сервисов.

## 🔗 Доступы (Default)

*   **Nuxt dev-server (HMR):** [http://localhost:3000](http://localhost:3000)
*   **Nginx (prod local):** [http://localhost:8060](http://localhost:8060)

---
*Подробная инструкция по установке и настройке находится в [SETUP.md](SETUP.md).*
