# ==========================================
# Nuxt 4 (SPA) Docker (Boilerplate)
# ==========================================

.PHONY: \
	help check-files check-files-prod \
	up up-prod down down-prod restart build rebuild rebuild-prod \
	logs logs-prod logs-node logs-nginx-prod \
	status \
	shell-node shell-nginx-prod \
	setup install-deps \
	npm npm-install npm-add npm-add-dev npm-generate npm-dev \
	info validate \
	clean clean-all dev-reset clean-prod clean-all-prod prod-reset

# Цвета для вывода
YELLOW=\033[0;33m
GREEN=\033[0;32m
RED=\033[0;31m
NC=\033[0m

# Переменные Compose
COMPOSE = docker compose -f docker-compose.yml
COMPOSE_PROD = docker compose --env-file .env.production -f docker-compose.prod.yml -f docker-compose.prod.local.yml

# Порт Nuxt (dev) из .env, по умолчанию 3000
NUXT_PORT := $(shell grep '^NUXT_PORT=' .env 2>/dev/null | cut -d '=' -f 2- | tr -d '[:space:]')
ifeq ($(NUXT_PORT),)
NUXT_PORT := 3000
endif

# Порт Nginx (prod local) из .env.production, по умолчанию 8060
NGINX_PORT := $(shell grep '^NGINX_PORT=' .env.production 2>/dev/null | cut -d '=' -f 2- | tr -d '[:space:]')
ifeq ($(NGINX_PORT),)
NGINX_PORT := 8060
endif

# Сервисы (имена сервисов из compose-файлов)
NODE_SERVICE=nuxt-node-spa
NGINX_SERVICE=nuxt-nginx-spa

help: ## Показать справку
	@echo "$(YELLOW)Nuxt 4 (SPA) Docker Boilerplate$(NC)"
	@echo "======================================"
	@grep -E '^[a-zA-Z_-]+:.*?## .*$$' $(MAKEFILE_LIST) | sort | awk 'BEGIN {FS = ":.*?## "}; {printf "$(GREEN)%-20s$(NC) %s\n", $$1, $$2}'

check-files: ## Проверить наличие всех необходимых файлов (dev)
	@echo "$(YELLOW)Проверка файлов конфигурации...$(NC)"
	@test -f docker-compose.yml || (echo "$(RED)✗ docker-compose.yml не найден$(NC)" && exit 1)
	@test -f .env || (echo "$(RED)✗ .env не найден. Выполните: cp .env.docker .env$(NC)" && exit 1)
	@test -f docker/node.Dockerfile || (echo "$(RED)✗ docker/node.Dockerfile не найден$(NC)" && exit 1)
	@test -f package.json || (echo "$(RED)✗ package.json не найден. Убедитесь, что Nuxt-проект создан$(NC)" && exit 1)
	@echo "$(GREEN)✓ Все файлы на месте$(NC)"

check-files-prod: ## Проверить наличие файлов для prod
	@echo "$(YELLOW)Проверка файлов конфигурации...$(NC)"
	@test -f docker-compose.prod.yml || (echo "$(RED)✗ docker-compose.prod.yml не найден$(NC)" && exit 1)
	@test -f docker-compose.prod.local.yml || (echo "$(RED)✗ docker-compose.prod.local.yml не найден$(NC)" && exit 1)
	@test -f .env.production || (echo "$(RED)✗ .env.production не найден. Создайте его из .env.production.example$(NC)" && exit 1)
	@test -f docker/nginx.Dockerfile || (echo "$(RED)✗ docker/nginx.Dockerfile не найден$(NC)" && exit 1)
	@test -f docker/nginx/conf.d/nuxt.conf || (echo "$(RED)✗ docker/nginx/conf.d/nuxt.conf не найден$(NC)" && exit 1)
	@echo "$(GREEN)✓ Все файлы на месте$(NC)"

# --- Управление контейнерами ---

up: check-files ## Запустить контейнеры (Dev)
	$(COMPOSE) up -d
	@echo "$(GREEN)✓ Проект запущен на http://localhost:$(NUXT_PORT)$(NC)"

up-prod: check-files-prod ## Запустить контейнеры (Prod, локально)
	$(COMPOSE_PROD) up -d --build
	@echo "$(GREEN)✓ Проект (Prod) запущен на http://localhost:$(NGINX_PORT)$(NC)"

down: ## Остановить контейнеры
	$(COMPOSE) down

down-prod: ## Остановить контейнеры (Prod)
	$(COMPOSE_PROD) down

restart: ## Перезапустить контейнеры
	$(COMPOSE) restart

build: ## Собрать образы (Dev)
	$(COMPOSE) build

rebuild: ## Пересобрать образы без кэша (Dev)
	$(COMPOSE) build --no-cache

rebuild-prod: ## Пересобрать prod образы без кэша
	$(COMPOSE_PROD) build --no-cache

status: ## Статус контейнеров
	$(COMPOSE) ps

# --- Логи ---

logs: ## Показать логи всех сервисов (Dev)
	$(COMPOSE) logs -f

logs-prod: ## Показать логи всех сервисов (Prod)
	$(COMPOSE_PROD) logs -f

logs-node: ## Просмотр логов Node (Nuxt HMR)
	$(COMPOSE) logs -f $(NODE_SERVICE)

logs-nginx-prod: ## Просмотр логов Nginx (Prod)
	$(COMPOSE_PROD) logs -f $(NGINX_SERVICE)

# --- Shell-доступ ---

shell-node: ## Подключиться к контейнеру Node
	$(COMPOSE) exec $(NODE_SERVICE) sh

shell-nginx-prod: ## Подключиться к контейнеру Nginx (Prod)
	$(COMPOSE_PROD) exec $(NGINX_SERVICE) sh

# --- Инициализация ---

setup: ## Полная инициализация проекта с нуля
	@if [ ! -f .env ]; then \
		echo "$(YELLOW)Создаю .env из .env.docker...$(NC)"; \
		cp .env.docker .env; \
	fi
	@make check-files
	@make build
	$(COMPOSE) up -d --wait
	@echo "$(GREEN)✓ Проект готов: http://localhost:$(NUXT_PORT)$(NC)"

install-deps: ## Установить NPM зависимости в контейнере
	$(COMPOSE) exec $(NODE_SERVICE) npm install

# --- Команды NPM ---

npm: ## Запустить произвольную npm-команду (make npm CMD="run lint")
	$(COMPOSE) exec $(NODE_SERVICE) npm $(CMD)

npm-install: ## Установить NPM зависимости (npm install)
	$(COMPOSE) exec $(NODE_SERVICE) npm install

npm-add: ## Установить пакет (make npm-add PACKAGE=@pinia/nuxt)
	$(COMPOSE) exec $(NODE_SERVICE) npm install $(PACKAGE)

npm-add-dev: ## Установить dev-пакет (make npm-add-dev PACKAGE=eslint)
	$(COMPOSE) exec $(NODE_SERVICE) npm install -D $(PACKAGE)

npm-dev: ## Запустить Nuxt dev-server вручную
	$(COMPOSE) exec $(NODE_SERVICE) npm run dev -- --host 0.0.0.0 --port 3000

npm-generate: ## Сгенерировать статику SPA (npm run generate → .output/public)
	$(COMPOSE) exec $(NODE_SERVICE) npm run generate

# --- Утилиты ---

info: ## Показать информацию о проекте
	@echo "$(YELLOW)Nuxt 4 (SPA) Docker Environment$(NC)"
	@echo "======================================"
	@echo "$(GREEN)Сервисы:$(NC)"
	@echo "  • Node.js 24 (Alpine) + Nuxt — dev-сервер с HMR"
	@echo "  • Nginx 1.31 (Alpine)        — отдача статики .output/public/ (prod)"
	@echo ""
	@echo "$(GREEN)Режим рендеринга:$(NC) SPA (ssr: false → пустой HTML, страницу рисует браузер)"
	@echo ""
	@echo "$(GREEN)Порты:$(NC)"
	@echo "  • $(NUXT_PORT) - Nuxt dev-server (dev)"
	@echo "  • $(NGINX_PORT) - Nginx (prod local)"

validate: ## Проверить доступность сервисов по HTTP
	@echo "$(YELLOW)Проверка работы сервисов...$(NC)"
	@echo -n "Nuxt dev (http://localhost:$(NUXT_PORT)): "
	@curl -s -o /dev/null -w "%{http_code}" http://localhost:$(NUXT_PORT) && echo " $(GREEN)✓$(NC)" || echo " $(RED)✗$(NC)"
	@echo "$(YELLOW)Статус контейнеров:$(NC)"
	@$(COMPOSE) ps --format "table {{.Name}}\t{{.Status}}\t{{.Ports}}"

# --- Очистка ---

clean: ## Удалить контейнеры и тома (Dev)
	$(COMPOSE) down -v
	@echo "$(RED)! Dev-контейнеры и тома удалены$(NC)"

clean-all: ## Полная очистка dev (контейнеры, образы, тома)
	@echo "$(YELLOW)Полная очистка...$(NC)"
	$(COMPOSE) down -v --rmi all
	@echo "$(GREEN)✓ Выполнена полная очистка$(NC)"

dev-reset: clean-all build up ## Сброс среды разработки
	@echo "$(GREEN)✓ Среда разработки сброшена и перезапущена!$(NC)"

clean-prod: ## Удалить prod контейнеры и тома
	$(COMPOSE_PROD) down -v
	@echo "$(RED)! Prod контейнеры и тома удалены$(NC)"

clean-all-prod: ## Полная очистка prod (контейнеры, образы, тома)
	@echo "$(YELLOW)Полная очистка prod...$(NC)"
	$(COMPOSE_PROD) down -v --rmi all
	@echo "$(GREEN)✓ Выполнена полная очистка prod$(NC)"

prod-reset: clean-all-prod rebuild-prod up-prod ## Сброс prod среды
	@echo "$(GREEN)✓ Prod среда сброшена и перезапущена!$(NC)"

.DEFAULT_GOAL := help
