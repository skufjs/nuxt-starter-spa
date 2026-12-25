# Nuxt Boilerplate — SPA (Nuxt 4 + Nginx + статика)

**Boilerplate** для проектов на Nuxt 4 в режиме **SPA (Single Page Application, `ssr: false`)** в Docker.

> **Что такое SPA?** Коротко: сервер отдаёт почти пустой HTML и JS, а страницу рисует **браузер**. По сути это обычное приложение на Vue, но с удобствами Nuxt: страницы по именам файлов, автоимпорт, `useFetch`. Node в production не нужен.

## 🎯 Для каких проектов

| Что делаете | Почему | Что брать |
|---|---|---|
| Лендинг, портфолио, документация, блог компании | Содержимое одинаково для всех и меняется редко | `nuxt-starter-ssg` |
| **Админка, CRM, дашборд, личный кабинет, внутренний инструмент** | Всё за логином, поисковики не нужны | **`nuxt-starter-spa` (этот)** |
| Интернет-магазин, новости, объявления, соцсеть, поиск билетов | Данные меняются часто или у каждого свои, а поисковики нужны | `nuxt-starter-ssr` |
| Магазин с блогом и админкой, сервис с лендингом и кабинетом, медиа | В одном проекте есть страницы разных видов | `nuxt-starter-hybrid` |
| Виджет, учебный проект на чистом Vue | Возможности Nuxt не нужны | `vue-starter-vite` |
| Сайт вместе с бэкендом на NestJS | Нужны база, очередь, вход | `nestjs-starter-*-nuxt` |

Не уверены — берите `nuxt-starter-hybrid`: без правил он работает как SSR, а нужный режим включается одной строкой для любого адреса.

| | **SPA** | SSG | SSR | Hybrid |
|---|---|---|---|---|
| Кто создаёт страницу | браузер | сборка | сервер, на каждый запрос | зависит от адреса |
| Поисковики и превью в соцсетях | плохо | отлично | отлично | отлично, кроме `ssr: false` |
| Свои данные у каждого посетителя | да | только в браузере | да | да, без кеша |
| Как обновить содержимое | само, через API | пересобрать сайт | само | само, по сроку кеша |
| Папка `server/` в production | не работает | не работает | работает | работает |
| Что в production | Nginx | Nginx | Node и Nginx | Node и Nginx |

## 🚀 Основные возможности

*   **Nuxt 4** и **Node.js 24 (Alpine)**. Правки кода появляются в браузере сразу (HMR).
*   **Nginx 1.31 (Alpine)** в production: отдаёт готовые файлы. Node там не запускается.
*   **Development** и **Production** разделены: отдельные compose-файлы и образы.
*   **Режим уже настроен** в `nuxt.config.ts`, пример страницы показывает его работу.
*   **Makefile** для всех операций.

## 🛠 Быстрый старт (Development)

1.  Создайте проект:
    ```bash
    npm create nuxt@latest my-nuxt-app -- --template minimal --packageManager npm --no-gitInit --no-modules
    cd my-nuxt-app
    ```
2.  Скопируйте в него файлы boilerplate — шаг 2 в [SETUP.md](SETUP.md).
3.  Запустите:
    ```bash
    cp .env.docker .env
    make setup
    ```

## ⚙️ Подробная настройка SPA

Режим включает одна строка в `nuxt.config.ts`, в заготовке она уже есть:

```ts
export default defineNuxtConfig({
  ssr: false,
});
```

### Данные

Все запросы делает браузер, прямо к API:

```ts
const { apiBase } = useRuntimeConfig().public;
const { data, status, error } = useFetch('/orders', { baseURL: apiBase });
```

- `await` перед `useFetch` не нужен: страница сразу откроется, а пока `status` равен `pending`, покажите загрузку.
- Если API на другом домене, в нём нужно разрешить CORS для адреса сайта.
- Папка `server/` в production не работает: сервера нет.

### Страницы за логином

Файл `app/middleware/auth.global.ts` выполняется перед каждой страницей:

```ts
export default defineNuxtRouteMiddleware((to) => {
  const user = useState('user');
  if (!user.value && to.path !== '/login') return navigateTo('/login');
});
```

Это удобство, а не защита: права обязан проверять API.

### Экран загрузки

Пока загружается JS, посетитель видит пустую страницу. Положите в `app/spa-loading-template.html` обычный HTML со стилями, и до запуска Nuxt будет виден он.

### Адреса страниц

Nginx на любой неизвестный адрес отдаёт `200.html`, а дальше страницу выбирает Nuxt. Поэтому `/orders/5` открывается и по прямой ссылке. Страницу «не найдено» показывает тоже Nuxt, а код ответа всегда 200.

### Переменные

`NUXT_PUBLIC_*` вписываются в файлы сайта **при сборке**. После правки `.env.production` выполните `make up-prod`: одного перезапуска мало. Новую переменную добавьте в четыре места:

1. `runtimeConfig.public` в `nuxt.config.ts`;
2. `.env.docker` и `.env.production.example` (и в свои `.env`, `.env.production`);
3. `args` в `docker-compose.prod.yml`;
4. `ARG` в `docker/nginx.Dockerfile`.

Секретов в этом режиме быть не может: всё, что есть в файлах сайта, видно любому.

## 📂 Структура проекта

*   `nuxt.config.ts` — режим и настройки Nuxt.
*   `app/app.vue`, `app/pages/` — страницы.
*   `docker/node.Dockerfile` — разработка.
*   `docker/nginx.Dockerfile` — сборка сайта и Nginx с готовыми файлами.
*   `docker/nginx/conf.d/nuxt.conf` — настройки Nginx.
*   `docker-compose.yml` — разработка.
*   `docker-compose.prod.yml` — production на сервере.
*   `docker-compose.prod.local.yml` — добавка для запуска production на своей машине.
*   `Makefile` — главный пульт управления проектом.

Production устроен так:

```text
Browser → Nginx (:80) → готовые файлы внутри образа
```

## 💻 Основные команды (Makefile)

*   `make up` — Запустить проект в dev-режиме (Nuxt HMR на порту `3000`).
*   `make up-prod` — Запустить production-сборку локально (Nginx на порту `8060`).
*   `make down` — Остановить контейнеры.
*   `make setup` — Полная инициализация проекта.
*   `make npm-require PACKAGE=@pinia/nuxt` — Установить npm-пакет в контейнере.
*   `make npm-generate` — Сгенерировать SPA-статику (`.output/public/`).
*   `make shell-node` — Войти в консоль Node-контейнера.
*   `make info` — Показать информацию о портах и сервисах.
*   `make logs` — Просмотр логов всех сервисов.

## 🔗 Доступы (Default)

*   **Nuxt dev-server (HMR):** [http://localhost:3000](http://localhost:3000)
*   **Nginx (prod local):** [http://localhost:8060](http://localhost:8060)

---
*Подробная инструкция по установке и настройке находится в [SETUP.md](SETUP.md).*
