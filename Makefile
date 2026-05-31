# ==========================================
# Vue Full SPA Docker (Boilerplate)
# Vite + Vue Router + Pinia + Vitest + ESLint + Prettier
# ==========================================

.PHONY: \
	help check-files check-files-prod \
	up up-prod down down-prod restart build rebuild rebuild-prod \
	logs logs-prod logs-node logs-nginx-prod \
	status \
	shell-node shell-nginx-prod \
	setup install-deps \
	npm npm-install npm-add npm-add-dev npm-build npm-dev \
	npm-lint npm-format npm-test npm-type-check \
	info validate \
	clean clean-all dev-reset clean-prod clean-all-prod prod-reset

# Цвета для вывода
YELLOW=\033[0;33m
GREEN=\033[0;32m
RED=\033[0;31m
NC=\033[0m

# Переменные Compose
COMPOSE = docker compose -f docker-compose.yml
COMPOSE_PROD = docker compose --env-file .env.production -f docker-compose.prod.local.yml

# Порт Vite (dev) из .env, по умолчанию 5173
VITE_PORT := $(shell grep '^VITE_PORT=' .env 2>/dev/null | cut -d '=' -f 2- | tr -d '[:space:]')
ifeq ($(VITE_PORT),)
VITE_PORT := 5173
endif

# Порт Nginx (prod local) из .env, по умолчанию 8060
NGINX_PORT := $(shell grep '^NGINX_PORT=' .env 2>/dev/null | cut -d '=' -f 2- | tr -d '[:space:]')
ifeq ($(NGINX_PORT),)
NGINX_PORT := 8060
endif

# Сервисы (имена сервисов из compose-файлов)
NODE_SERVICE=vue-node-spa
NGINX_SERVICE=vue-nginx-spa

help: ## Показать справку
	@echo "$(YELLOW)Vue Full SPA Docker Boilerplate$(NC)"
	@echo "======================================"
	@grep -E '^[a-zA-Z_-]+:.*?## .*$$' $(MAKEFILE_LIST) | sort | awk 'BEGIN {FS = ":.*?## "}; {printf "$(GREEN)%-20s$(NC) %s\n", $$1, $$2}'

check-files: ## Проверить наличие всех необходимых файлов (dev)
	@echo "$(YELLOW)Проверка файлов конфигурации...$(NC)"
	@test -f docker-compose.yml || (echo "$(RED)✗ docker-compose.yml не найден$(NC)" && exit 1)
	@test -f .env || (echo "$(RED)✗ .env не найден. Выполните: cp .env.docker .env$(NC)" && exit 1)
	@test -f docker/node.Dockerfile || (echo "$(RED)✗ docker/node.Dockerfile не найден$(NC)" && exit 1)
	@test -f package.json || (echo "$(RED)✗ package.json не найден. Убедитесь, что Vue-проект создан$(NC)" && exit 1)
	@echo "$(GREEN)✓ Все файлы на месте$(NC)"

check-files-prod: ## Проверить наличие файлов для prod
	@echo "$(YELLOW)Проверка файлов конфигурации...$(NC)"
	@test -f docker-compose.prod.local.yml || (echo "$(RED)✗ docker-compose.prod.local.yml не найден$(NC)" && exit 1)
	@test -f .env.production || (echo "$(RED)✗ .env.production не найден. Создайте его из .env.production.example$(NC)" && exit 1)
	@test -f docker/nginx.Dockerfile || (echo "$(RED)✗ docker/nginx.Dockerfile не найден$(NC)" && exit 1)
	@test -f docker/nginx/conf.d/vue.conf || (echo "$(RED)✗ docker/nginx/conf.d/vue.conf не найден$(NC)" && exit 1)
	@echo "$(GREEN)✓ Все файлы на месте$(NC)"

# --- Управление контейнерами ---

up: check-files ## Запустить контейнеры (Dev)
	$(COMPOSE) up -d
	@echo "$(GREEN)✓ Проект запущен на http://localhost:$(VITE_PORT)$(NC)"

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

logs-node: ## Просмотр логов Node (Vite HMR)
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
	@make build
	@make up
	@echo "$(GREEN)✓ Проект готов: http://localhost:$(VITE_PORT)$(NC)"

install-deps: ## Установить NPM зависимости в контейнере
	$(COMPOSE) exec $(NODE_SERVICE) npm install

# --- Команды NPM ---

npm: ## Запустить произвольную npm-команду (make npm CMD="run lint")
	$(COMPOSE) exec $(NODE_SERVICE) npm $(CMD)

npm-install: ## Установить NPM зависимости (npm install)
	$(COMPOSE) exec $(NODE_SERVICE) npm install

npm-add: ## Установить пакет (make npm-add PACKAGE=axios)
	$(COMPOSE) exec $(NODE_SERVICE) npm install $(PACKAGE)

npm-add-dev: ## Установить dev-пакет (make npm-add-dev PACKAGE=eslint)
	$(COMPOSE) exec $(NODE_SERVICE) npm install -D $(PACKAGE)

npm-dev: ## Запустить Vite dev-server вручную
	$(COMPOSE) exec $(NODE_SERVICE) npm run dev -- --host 0.0.0.0

npm-build: ## Собрать production-статику (npm run build)
	$(COMPOSE) exec $(NODE_SERVICE) npm run build

npm-lint: ## Запустить ESLint (npm run lint)
	$(COMPOSE) exec $(NODE_SERVICE) npm run lint

npm-format: ## Запустить Prettier (npm run format)
	$(COMPOSE) exec $(NODE_SERVICE) npm run format

npm-test: ## Запустить Vitest (npm run test:unit)
	$(COMPOSE) exec $(NODE_SERVICE) npm run test:unit

npm-type-check: ## Проверка типов TypeScript (npm run type-check)
	$(COMPOSE) exec $(NODE_SERVICE) npm run type-check

# --- Утилиты ---

info: ## Показать информацию о проекте
	@echo "$(YELLOW)Vue Full SPA Docker Environment$(NC)"
	@echo "======================================"
	@echo "$(GREEN)Стек:$(NC) Vite + Vue Router + Pinia + Vitest + ESLint + Prettier"
	@echo "$(GREEN)Сервисы:$(NC)"
	@echo "  • Node.js 24 (Alpine) + Vite — dev-сервер с HMR"
	@echo "  • Nginx 1.29 (Alpine)        — отдача статики dist/ (prod)"
	@echo ""
	@echo "$(GREEN)Структура:$(NC)"
	@echo "  • docker/  - Dockerfiles и конфиги сервисов"
	@echo "  • .env     - единый файл настроек (Vite + Docker)"
	@echo ""
	@echo "$(GREEN)Порты:$(NC)"
	@echo "  • $(VITE_PORT) - Vite dev-server (dev)"
	@echo "  • $(NGINX_PORT) - Nginx (prod local)"

validate: ## Проверить доступность сервисов по HTTP
	@echo "$(YELLOW)Проверка работы сервисов...$(NC)"
	@echo -n "Vite dev (http://localhost:$(VITE_PORT)): "
	@curl -s -o /dev/null -w "%{http_code}" http://localhost:$(VITE_PORT) && echo " $(GREEN)✓$(NC)" || echo " $(RED)✗$(NC)"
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
