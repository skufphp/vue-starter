# Инструкция по работе с Vue Boilerplate (Full SPA)

Этот boilerplate предназначен для быстрого развертывания **полноценного Vue SPA** (Vue Router + Pinia + Vitest + ESLint + Prettier, опционально TypeScript), сгенерированного через `npm create vue@latest`, в Docker с архитектурой **Vite dev-server (Node.js 24) для разработки + Nginx 1.29 для production**.

> Если нужен минимальный «голый» Vue + Vite без Router/Pinia/Vitest — смотрите соседний boilerplate `vue-starter-vite`.

---

## Содержание

1. [Для каких приложений подходит](#для-каких-приложений-подходит)
2. [Node vs Nginx: зачем нужен Nginx](#node-vs-nginx-зачем-нужен-nginx)
3. [Структура проекта](#структура-проекта)
4. [Быстрый старт (Development)](#быстрый-старт-development)
5. [Работа с окружениями](#работа-с-окружениями)
6. [Команды Makefile](#команды-makefile)
7. [Production-деплой](#production-деплой)
8. [Архитектура Docker](#архитектура-docker)
9. [Переменные окружения Vite](#переменные-окружения-vite)
10. [SSL/TLS (HTTPS)](#ssltls-https)
11. [Troubleshooting](#troubleshooting)

---

## Для каких приложений подходит

### ✅ Vue SPA (Single Page Application) — основной сценарий
Полноценное Vue-приложение на Vite: Vue Router (history mode), Pinia, юнит-тесты (Vitest), линтинг/форматирование (ESLint/Prettier), компонентная архитектура.
**Примеры:** дашборды, админки, клиентские порталы, лендинги.

### ✅ Frontend для отдельного API-бэкенда
SPA общается с backend (Laravel, Node, Go и т.д.) по HTTP/REST/GraphQL. Бэкенд — отдельный сервис/контейнер.

### ✅ Статические сайты на Vite
Любой проект, который собирается командой `npm run build` в статику (`dist/`).

**Итог:** подходит для SPA, frontend-only проектов, статических сайтов.

---

## Node vs Nginx: зачем нужен Nginx

Частый вопрос: «У Node свой сервер, зачем Nginx?». Ответ зависит от окружения:

| Окружение      | Сервер                | Почему                                                                                   |
|----------------|-----------------------|------------------------------------------------------------------------------------------|
| Development    | Vite dev-server (Node)| HMR, мгновенная пересборка, source maps. Nginx тут не нужен.                              |
| Production     | Nginx                 | Dev-сервер Vite не для боевой нагрузки. Nginx — стандарт раздачи статики (gzip, cache).   |

В production мы **собираем** проект (`npm run build` → `dist/`) и отдаём готовую статику через Nginx. Это самый эффективный и распространённый подход в экосистеме Vue/Vite. Node-рантайм в проде вообще не запускается — раздаётся только статика.

---

## Структура проекта

```text
├── docker/
│   ├── node.Dockerfile           # Multi-stage: node-base → development (Vite HMR)
│   ├── nginx.Dockerfile          # Multi-stage: frontend-build → nginx-base → production
│   └── nginx/
│       └── conf.d/
│           └── vue.conf          # SPA-конфиг (try_files, gzip, кеш ассетов, security headers)
├── docker-compose.yml            # Базовая конфигурация и разработка (Vite HMR)
├── docker-compose.prod.yml       # Прод-конфигурация (деплой, без проброса портов)
├── docker-compose.prod.local.yml # Prod: локальный запуск (сборка из Dockerfile)
├── .dockerignore                 # Исключения из контекста сборки
├── .env.docker                   # Шаблон Docker-переменных для .env
├── .env.production.example        # Пример production-переменных
├── Makefile                      # Автоматизация всех операций
└── README.md / SETUP.md          # Документация по проекту
```

---

## Быстрый старт (Development)

### Предварительные требования

- **Docker** ≥ 24.0 и **Docker Compose** ≥ 2.20
- **Git**
- Node.js на хосте **не требуется** — всё работает через Docker.

### Шаг 1. Создание полноценного Vue SPA-проекта

```bash
npm create vue@latest my-vue-app
cd my-vue-app
```

В интерактивном диалоге скаффолдера ответьте **«да»** на:
> - **Vue Router** (маршрутизация),
> - **Pinia** (состояние),
> - **Vitest** (Unit Testing),
> - **ESLint** (линтинг),
> - **Prettier** (форматирование).
>
> **TypeScript** — опционально (если включите, скаффолдер добавит скрипт `type-check` и `vite.config.ts`).

> Если Node.js на хост ставить не хочется, проект можно сгенерировать через временный контейнер:
> ```bash
> docker run --rm -it -v "$(pwd)":/app -w /app node:24-alpine \
>   npm create vue@latest .
> ```

### Шаг 2. Копирование файлов boilerplate

Скопируйте в корень Vue-проекта:
- Папку `docker/` (со всеми подпапками)
- Файлы `docker-compose.yml`, `docker-compose.prod.yml`, `docker-compose.prod.local.yml`
- Файлы `Makefile`, `.dockerignore`, `.env.docker`, `.env.production.example`

### Шаг 3. Настройка .env

```bash
cp .env.docker .env
```

В `.env` при необходимости поменяйте порты и переменные:

```dotenv
VITE_PORT=5173
NGINX_PORT=8060
VITE_APP_TITLE=Vue Starter
# VITE_API_BASE_URL=http://localhost:8000/api
```

### Шаг 4. (Рекомендуется) Настройка `vite.config.*` для HMR в Docker

Скаффолдер `npm create vue@latest` уже создаёт `vite.config.js` (или `vite.config.ts`, если выбран TypeScript) с плагином Vue и алиасом `@` → `src`. Чтобы Hot Module Replacement стабильно работал из контейнера (особенно на Windows/macOS), добавьте блок `server`:

```typescript
import { fileURLToPath, URL } from 'node:url'
import { defineConfig } from 'vite'
import vue from '@vitejs/plugin-vue'

export default defineConfig({
  plugins: [vue()],
  resolve: {
    // Алиас @ -> src добавляется скаффолдером create vue автоматически
    alias: {
      '@': fileURLToPath(new URL('./src', import.meta.url)),
    },
  },
  server: {
    host: '0.0.0.0',
    port: 5173,
    watch: {
      usePolling: true,
    },
  },
})
```

> Для JavaScript-варианта (`vite.config.js`) синтаксис идентичен — просто без типов.

### Шаг 5. Запуск

```bash
make setup
```

Эта команда автоматически:
1. Создаст `.env` из `.env.docker` (если его ещё нет)
2. Соберёт Docker-образ
3. Запустит контейнер Node + Vite
4. Установит зависимости (`npm ci` / `npm install`) и поднимет dev-сервер

**Готово!** Проект доступен:
- **Vite dev-server (HMR):** http://localhost:5173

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
- Код монтируется из хоста (изменения применяются мгновенно через HMR)
- `node_modules` живёт в именованном volume (не перетирается папкой с хоста)
- `CHOKIDAR_USEPOLLING=true` для стабильного HMR в Docker

### Production (локальная проверка)

```bash
cp .env.production.example .env.production
make up-prod
```

Особенности prod-режима:
- Multi-stage сборка: `npm run build` → копирование `dist/` в образ Nginx
- Иммутабельный образ — код внутрь не монтируется
- Nginx отдаёт статику с gzip и кешированием хешированных ассетов
- Поддержка Vue Router history mode (`try_files … /index.html`)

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
| `make rebuild` | Пересобрать dev-образы без кэша |
| `make rebuild-prod` | Пересобрать prod-образы без кэша |
| `make status` | Статус контейнеров |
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
| `make logs-node` | Node (Vite HMR) |
| `make logs-nginx-prod` | Nginx (prod) |
| `make shell-node` | Консоль Node-контейнера |
| `make shell-nginx-prod` | Консоль Nginx-контейнера (prod) |

### Зависимости и сборка

| Команда | Описание |
|---------|----------|
| `make setup` | Полная инициализация проекта |
| `make install-deps` | `npm install` в контейнере |
| `make npm CMD="run lint"` | Любая npm-команда |
| `make npm-install` | `npm install` |
| `make npm-add PACKAGE=axios` | `npm install <pkg>` |
| `make npm-add-dev PACKAGE=eslint` | `npm install -D <pkg>` |
| `make npm-dev` | Запустить Vite вручную |
| `make npm-build` | Production-сборка (`npm run build`) |
| `make info` | Информация о проекте/портах |
| `make validate` | Проверка HTTP-доступности |

### Линт и тесты в контейнере

Эти таргеты работают поверх скриптов, которые добавляет `npm create vue@latest` в `package.json`:

| Команда | Описание |
|---------|----------|
| `make npm-lint` | ESLint (`npm run lint`) |
| `make npm-format` | Prettier (`npm run format`) |
| `make npm-test` | Vitest (`npm run test:unit`) |
| `make npm-type-check` | Проверка типов TypeScript (`npm run type-check`, если выбран TS) |

> Линт и тесты намеренно НЕ встроены в `nginx.Dockerfile`: образ собирается из уже проверенного кода, а `lint`/`test` гоняются локально или в CI до сборки прод-образа.

---

## Production-деплой

Минимальная последовательность для локальной проверки production-режима:

```bash
cp .env.production.example .env.production
make up-prod
make logs-prod
```

Для реального деплоя используется `docker-compose.prod.yml` (без проброса портов — порт публикует внешний reverse proxy / ingress).

Что важно проверить перед деплоем:
- Корректные значения `VITE_*` (они встраиваются в бандл при сборке!)
- Настройки внешнего reverse proxy / TLS-терминации, если HTTPS завершается вне контейнера
- Политику перезапуска и мониторинг контейнеров

---

## Архитектура Docker

### Development

```text
        ┌─────────────┐
        │   Browser   │
        └──────┬──────┘
               │ :5173 (HMR)
        ┌──────▼───────────┐
        │  Node 24 + Vite  │  ← код смонтирован с хоста (.:/app)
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
        │    Nginx    │  ← статика dist/ внутри образа
        │  (Alpine)   │
        └─────────────┘
```

### Ключевая идея

В development работает горячая перезагрузка через Vite. В production проект собирается в статику (`dist/`) на этапе `frontend-build` и копируется в самодостаточный образ Nginx — Node-рантайм в проде не используется.

---

## Переменные окружения Vite

В отличие от Laravel, переменные Vite (`VITE_*`) **встраиваются в бандл во время сборки** (`npm run build`), а не читаются в рантайме.

Последствия:
- Для разных окружений (staging/production) нужны **разные сборки** образа.
- Менять `VITE_*` без пересборки бесполезно — значение уже «зашито» в JS-бандл.
- В коде переменные доступны через `import.meta.env.VITE_*`.

Если нужен runtime-config без пересборки — используйте подход с подстановкой через Nginx (`sub_filter`) или внешний `config.js`, подключаемый в `index.html`.

---

## SSL/TLS (HTTPS)

По умолчанию boilerplate рассчитан на работу по HTTP. Для production HTTPS обычно завершается:
- либо на внешнем reverse proxy / ingress,
- либо на балансировщике перед контейнерами.

Если TLS нужен внутри контейнера, добавьте SSL-серверный блок в `docker/nginx/conf.d/vue.conf` и смонтируйте сертификаты.

---

## Troubleshooting

### Сайт не открывается (dev)
- Проверьте `make status`
- Проверьте `make logs-node`
- Убедитесь, что порт `VITE_PORT` (5173) свободен

### HMR не работает
- Убедитесь, что в `vite.config.*` задано `server.host = '0.0.0.0'` и `server.watch.usePolling = true`
- Проверьте, что `CHOKIDAR_USEPOLLING=true` (задаётся в `docker-compose.yml`)
- Проверьте проброс порта `5173:5173`

### `node_modules` «красные» в IDE
- Выполните один раз `npm install` на хосте (только для подсветки), или
- Настройте Node.js интерпретатор из Docker в JetBrains IDE
  (`Settings → Languages & Frameworks → Node.js`, образ `node:24-alpine`)

### Production-сборка не отдаётся / 404 при перезагрузке страницы
- Убедитесь, что `npm run build` отрабатывает без ошибок (`make npm-build`)
- SPA-маршруты обрабатываются через `try_files … /index.html` — проверьте `vue.conf`

### Новый пакет не виден в контейнере
- Устанавливайте пакеты через контейнер: `make npm-add PACKAGE=<pkg>`
- Не запускайте `npm install` на хосте под другой ОС — бинарники не запустятся в Alpine

### Vue Router: 404 при прямом заходе на маршрут (history mode)
- В history mode (`createWebHistory`) сервер должен отдавать `index.html` на любой маршрут — это уже настроено через `try_files $uri $uri/ /index.html` в `docker/nginx/conf.d/vue.conf`.
- Если используете hash mode (`createWebHashHistory`) — эта проблема не возникает, но URL содержит `#`.

### Pinia: «getActivePinia() was called but there was no active Pinia»
- Убедитесь, что `app.use(createPinia())` вызван в `src/main.js`/`main.ts` **до** `app.mount('#app')` и до обращения к любым store.

### `make npm-lint` / `npm-test` / `npm-type-check` падают с ошибкой «script not found»
- Эти таргеты рассчитаны на скрипты `lint`, `format`, `test:unit`, `type-check`, которые добавляет `npm create vue@latest`.
- Если проект создан без ESLint/Prettier/Vitest/TS — либо добавьте соответствующие скрипты в `package.json`, либо используйте минимальный `vue-starter-vite`.
