# ==============================================================================
# Многоэтапный образ Nginx — Alpine (Nuxt 4, режим SPA, production)
# ==============================================================================
# Назначение:
# - Production: генерирует SPA-статику через Nuxt (npm run generate при ssr: false)
#   и отдаёт содержимое .output/public/ через Nginx как самодостаточный образ.
#
# Context: корень проекта (.)
# Stages:
#   frontend-build — генерация SPA-статики Nuxt (npm run generate → /app/.output/public)
#   nginx-base     — общая база Nginx + конфиг для SPA
#   production     — финальный immutable-образ со статикой внутри
#
# ВАЖНО: при ssr: false Nuxt отдаёт «пустой» index.html (+200.html) и клиентский
# бандл — контент рендерится в браузере. Node-рантайм в проде НЕ нужен.
# ==============================================================================

# ==============================================================================
# Генерация SPA-статики через Nuxt (nuxt generate при ssr: false)
# ==============================================================================
FROM node:24.24.0-alpine AS frontend-build

WORKDIR /app

# Устанавливаем зависимости отдельным слоем для лучшего кеширования
COPY package*.json ./
RUN if [ -f package-lock.json ]; then npm ci; else npm install; fi

# Копируем проект и генерируем SPA-статику в /app/.output/public
COPY . ./
# Публичные настройки сайта: при сборке Nuxt вписывает их в готовые страницы
ARG NUXT_PUBLIC_APP_TITLE
ARG NUXT_PUBLIC_API_BASE
RUN npm run generate


# ==============================================================================
# Базовый образ Nginx
# ==============================================================================
FROM nginx:1.31.11-alpine AS nginx-base

WORKDIR /usr/share/nginx/html

# Удаляем дефолтный конфиг и подставляем SPA-конфиг Nuxt
RUN rm -f /etc/nginx/conf.d/default.conf
COPY docker/nginx/conf.d/nuxt.conf /etc/nginx/conf.d/default.conf


# ==============================================================================
# Production образ: статика .output/public внутри контейнера
# ==============================================================================
FROM nginx-base AS production

# Очищаем дефолтную статику Nginx
RUN rm -rf /usr/share/nginx/html/*

# Подкладываем сгенерированную SPA-статику Nuxt
COPY --from=frontend-build /app/.output/public /usr/share/nginx/html

# Финальные безопасные права на чтение публичных файлов
RUN set -eux; \
    find /usr/share/nginx/html -type d -exec chmod 755 {} \;; \
    find /usr/share/nginx/html -type f -exec chmod 644 {} \;

CMD ["nginx", "-g", "daemon off;"]
