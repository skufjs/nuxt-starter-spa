# Инструкция по работе с Nuxt Boilerplate — SPA

Этот boilerplate предназначен для быстрого развёртывания Nuxt 4 в режиме **SPA (`ssr: false`)** в Docker с архитектурой **Nuxt dev-server (Node.js 24) для разработки + Nginx 1.31 для production**.

---

## Содержание

1. [Режим SPA: суть и для каких приложений подходит](#режим-spa-суть-и-для-каких-приложений-подходит)
2. [Node vs Nginx: зачем нужен Nginx](#node-vs-nginx-зачем-нужен-nginx)
3. [Структура проекта](#структура-проекта)
4. [Быстрый старт (Development)](#быстрый-старт-development)
5. [Работа с окружениями](#работа-с-окружениями)
6. [Команды Makefile](#команды-makefile)
7. [Production-деплой](#production-деплой)
8. [Архитектура Docker](#архитектура-docker)
9. [Переменные окружения Nuxt](#переменные-окружения-nuxt)
10. [SSL/TLS (HTTPS)](#ssltls-https)
11. [Troubleshooting](#troubleshooting)

---

## Режим SPA: суть и для каких приложений подходит

**SPA (Single Page Application, `ssr: false`)** — сервер отдаёт почти пустой HTML + JS-бандл, а весь HTML строится **в браузере пользователя** после загрузки JS.

### ✅ Когда брать SPA
- Приложения «за логином»: админки, дашборды, CRM, внутренние тулы.
- SEO не важен (поисковики видят пустую страницу до выполнения JS).
- Нужен простой деплой как у Vite-SPA, без Node в проде.

### ❌ Когда SPA не подходит
- Нужен SEO/быстрый первый показ — берите SSG (`nuxt-starter-ssg`) или SSR (`nuxt-starter-ssr`).
- Контент должен быть в HTML сразу (соцсети, новости) — SSR/Hybrid.

---

## Node vs Nginx: зачем нужен Nginx

| Окружение      | Сервер                 | Почему                                                                            |
|----------------|------------------------|-----------------------------------------------------------------------------------|
| Development    | Nuxt dev-server (Node) | HMR, мгновенная пересборка, source maps. Nginx тут не нужен.                       |
| Production     | Nginx                  | Раздаёт SPA-статику (`.output/public/`). Node-рантайм в проде не нужен.            |

В production мы **собираем** проект (`npm run generate` при `ssr: false` → `.output/public/`) и отдаём статику через Nginx с SPA-фолбэком на `/200.html`.

---

## Структура проекта

```text
├── docker/
│   ├── node.Dockerfile           # Multi-stage: node-base → development (Nuxt HMR)
│   ├── nginx.Dockerfile          # Multi-stage: frontend-build (generate) → nginx-base → production
│   └── nginx/
│       └── conf.d/
│           └── nuxt.conf         # SPA-конфиг (try_files → /200.html, gzip, кеш /_nuxt/)
├── docker-compose.yml            # Базовая конфигурация и разработка (Nuxt HMR)
├── docker-compose.prod.yml       # Прод-конфигурация (деплой, без проброса портов)
├── docker-compose.prod.local.yml # Добавка к prod: открытый порт на своей машине
├── nuxt.config.ts                # Режим и настройки Nuxt
├── app/                          # Страницы
├── .dockerignore                 # Исключения из контекста сборки
├── .env.docker                   # Шаблон Docker-переменных для .env
├── .env.production.example       # Пример production-переменных
├── Makefile                      # Автоматизация всех операций
└── README.md / SETUP.md          # Документация по проекту
```

---

## Быстрый старт (Development)

### Предварительные требования

- **Docker** ≥ 24.0 и **Docker Compose** ≥ 2.20
- **Git**
- Node.js на хосте **не требуется** — всё работает через Docker.

### Шаг 1. Создание Nuxt-проекта

```bash
npm create nuxt@latest my-nuxt-app -- --template minimal --packageManager npm --no-gitInit --no-modules
cd my-nuxt-app
```

> Если Node.js на хосте нет, создайте проект через временный контейнер, из пустой папки `my-nuxt-app`:
> ```bash
> docker run --rm -it -v "$(pwd)":/app -w /app node:24.24.0-alpine \
>   npm create nuxt@latest . -- --template minimal --packageManager npm --no-gitInit --no-modules --force
> ```

### Шаг 2. Копирование файлов boilerplate

Выполните в папке проекта:

```bash
rsync -a --exclude .git --exclude .idea --exclude .DS_Store --exclude /README.md --exclude /SETUP.md \
  ~/WorkSpace/boilerplates/nuxt/nuxt-starter-spa/ ./
```

Команда добавит новые файлы и заменит три файла, созданных Nuxt: `nuxt.config.ts`, `app/app.vue` и `.gitignore`. Если в проекте уже есть свой код, папку `app/` не копируйте, а настройки из `nuxt.config.ts` перенесите вручную.

### Шаг 3. Режим SPA

Он уже включён в `nuxt.config.ts`. Подробная настройка — в [README.md](README.md), раздел «Подробная настройка SPA».

Там же включён опрос файлов (`usePolling`): без него Docker на Mac и Windows не всегда замечает правки.

### Шаг 4. Настройка .env

```bash
cp .env.docker .env
```

```dotenv
NUXT_PORT=3000
NUXT_PUBLIC_APP_TITLE="Nuxt Starter SPA"
# NUXT_PUBLIC_API_BASE=http://localhost:8000/api
```

### Шаг 5. Запуск

```bash
make setup
```

Эта команда соберёт образ, запустит контейнер, установит зависимости и дождётся, пока сайт ответит.

**Готово!**
- **Nuxt dev-server (HMR):** http://localhost:3000

---

## Работа с окружениями

### Development (по умолчанию)

```bash
make up          # Запустить
make down        # Остановить
make restart     # Перезапустить
make logs        # Логи всех сервисов
```

Особенности dev-режима:
- Код монтируется из хоста (HMR)
- `node_modules` живёт в именованном volume
- `CHOKIDAR_USEPOLLING=true` для стабильного HMR в Docker

### Production (локальная проверка)

```bash
cp .env.production.example .env.production
make up-prod
```

Особенности prod-режима:
- Multi-stage сборка: `npm run generate` (при `ssr: false`) → копирование `.output/public/` в образ Nginx
- Иммутабельный образ — код внутрь не монтируется
- Nginx отдаёт статику с gzip и кешированием `/_nuxt/`
- Любой неизвестный маршрут отдаёт `/200.html` (клиентский роутинг)

---

## Команды Makefile

### Управление контейнерами

| Команда | Описание |
|---------|----------|
| `make up` | Запустить проект (dev) |
| `make up-prod` | Запустить проект (prod, локально) |
| `make down` | Остановить dev-контейнеры |
| `make down-prod` | Остановить prod-контейнеры |
| `make restart` | Перезапустить контейнеры |
| `make build` | Собрать образы (dev) |
| `make build-prod` | Собрать образы (prod) |
| `make rebuild` | Пересобрать dev-образы без кэша |
| `make rebuild-prod` | Пересобрать prod-образы без кэша |
| `make status` | Статус контейнеров (dev) |
| `make status-prod` | Статус контейнеров (prod) |
| `make clean` | Удалить контейнеры и тома (dev) |
| `make clean-all` | Полная очистка dev (+ образы) |
| `make dev-reset` | Сброс среды разработки |
| `make clean-prod` | Удалить prod-контейнеры и тома |
| `make clean-all-prod` | Полная очистка prod (+ образы) |
| `make prod-reset` | Сброс prod-среды |

### Логи и shell

| Команда | Описание |
|---------|----------|
| `make logs` | Все dev-сервисы |
| `make logs-prod` | Все prod-сервисы |
| `make logs-node` | Node (Nuxt HMR) |
| `make logs-nginx-prod` | Nginx (prod) |
| `make shell-node` | Консоль Node-контейнера |
| `make shell-nginx-prod` | Консоль Nginx-контейнера (prod) |

### Зависимости и сборка

| Команда | Описание |
|---------|----------|
| `make setup` | Полная инициализация проекта |
| `make npm CMD="run lint"` | Любая npm-команда |
| `make npm-install` | `npm install` |
| `make npm-require PACKAGE=@pinia/nuxt` | `npm install <pkg>` |
| `make npm-require-dev PACKAGE=eslint` | `npm install -D <pkg>` |
| `make npm-generate` | Генерация SPA-статики (`npm run generate`) |
| `make info` | Информация о проекте/портах |
| `make validate` | Проверка HTTP-доступности |

---

## Production-деплой

```bash
cp .env.production.example .env.production
make up-prod
make logs-prod
```

Для сервера используется только `docker-compose.prod.yml`: порты наружу он не открывает.

**Dokploy:**
1. Создайте сервис типа **Compose** и укажите файл `docker-compose.prod.yml`.
2. Перенесите значения из `.env.production` в **Environment**. `NGINX_PORT` не нужен.
3. В **Domains** выберите сервис `nuxt-nginx-spa` и порт `80`. HTTPS берёт на себя Traefik.

Что важно проверить перед деплоем:
- Корректные значения `NUXT_PUBLIC_*` (они «запекаются» в клиентский бандл при сборке!)
- Настройки внешнего reverse proxy / TLS-терминации
- Политику перезапуска и мониторинг контейнеров

---

## Архитектура Docker

### Development

```text
        ┌─────────────┐
        │   Browser   │
        └──────┬──────┘
               │ :3000 (HMR)
        ┌──────▼───────────┐
        │  Node 24 + Nuxt  │  ← код смонтирован с хоста (.:/app)
        │   dev-server     │
        └──────────────────┘
```

### Production

```text
        ┌─────────────┐
        │   Browser   │
        └──────┬──────┘
               │ :80 / :8060
        ┌──────▼──────┐
        │    Nginx    │  ← SPA-статика .output/public/ внутри образа
        │  (Alpine)   │
        └─────────────┘
```

### Ключевая идея

В development работает горячая перезагрузка через Nuxt. В production проект собирается в SPA-статику (`.output/public/`) и копируется в самодостаточный образ Nginx — Node-рантайм в проде не используется. Контент рендерится в браузере.

---

## Переменные окружения Nuxt

`NUXT_PUBLIC_*` вписываются в файлы сайта **при сборке**. После правки `.env.production` выполните `make up-prod`: одного перезапуска мало. Новую переменную добавьте в четыре места:

1. `runtimeConfig.public` в `nuxt.config.ts`;
2. `.env.docker` и `.env.production.example` (и в свои `.env`, `.env.production`);
3. `args` в `docker-compose.prod.yml`;
4. `ARG` в `docker/nginx.Dockerfile`.

Секретов в этом режиме быть не может: всё, что есть в файлах сайта, видно любому.

---

## SSL/TLS (HTTPS)

По умолчанию boilerplate рассчитан на работу по HTTP. Для production HTTPS обычно завершается на внешнем reverse proxy / ingress или балансировщике. Если TLS нужен внутри контейнера, добавьте SSL-серверный блок в `docker/nginx/conf.d/nuxt.conf` и смонтируйте сертификаты.

---

## Troubleshooting

### Сайт не открывается (dev)
- Проверьте `make status`, `make logs-node`
- Убедитесь, что порт `NUXT_PORT` (3000) свободен

### HMR не работает
- Убедитесь, что в `nuxt.config.ts` задан `vite.server.watch.usePolling = true`
- Проверьте `CHOKIDAR_USEPOLLING=true` и проброс порта `3000:3000`

### Пустая страница / 404 при перезагрузке в проде
- Убедитесь, что в `nuxt.config.ts` стоит `ssr: false`
- Проверьте, что `npm run generate` отрабатывает без ошибок (`make npm-generate`)
- SPA-маршруты обрабатываются через `try_files … /200.html` — проверьте `nuxt.conf`

### Новый пакет не виден в контейнере
- Устанавливайте пакеты через контейнер: `make npm-require PACKAGE=<pkg>`
- Не запускайте `npm install` на хосте под другой ОС — бинарники не запустятся в Alpine
