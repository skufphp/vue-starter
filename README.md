# Vue Boilerplate (Full SPA: Vite + Vue Router + Pinia + Vitest + ESLint + Prettier)

Этот репозиторий — **полный boilerplate для реальных SPA-приложений** (админки, дашборды, клиентские порталы) на Vue. В отличие от минимального [`vue-starter-vite`](../vue-starter-vite), он рассчитан на проект, сгенерированный официальным скаффолдером `npm create vue@latest` со всем стеком: **Vue Router, Pinia, Vitest, ESLint, Prettier** (и опционально TypeScript).

Сделан по образу и подобию Laravel-стартера (`laravel-starter-nginx-uds`): та же структура `docker/`, те же имена compose-файлов и единый «язык команд» через `Makefile`.

> **Когда брать этот вариант, а когда `vue-starter-vite`?**
> - **`vue-starter` (этот):** полноценные SPA — маршрутизация (Vue Router), глобальное состояние (Pinia), юнит-тесты (Vitest), линтинг и форматирование (ESLint/Prettier). 90% реальных проектов.
> - **`vue-starter-vite`:** «голый» Vue + Vite без router/store/тестов — для виджетов, embed-приложений и обучения.

## 🚀 Основные возможности

*   **Полный SPA-стек (через `npm create vue@latest`):**
    *   **Vue Router** — клиентская маршрутизация в history mode.
    *   **Pinia** — управление состоянием.
    *   **Vitest** — юнит-тесты.
    *   **ESLint + Prettier** — линтинг и единый стиль кода.
    *   **TypeScript** — опционально (включается в диалоге скаффолдера).
*   **Современный стек инфраструктуры:**
    *   **Node.js 24 (Alpine)** — dev-сервер Vite с поддержкой **Hot Module Replacement (HMR)**.
    *   **Nginx 1.29 (Alpine)** — отдача собранной статики (`dist/`) в production.
*   **Разделение окружений:** готовые конфигурации для **Development** (монтирование кода + HMR) и **Production** (multi-stage сборка, иммутабельный образ со статикой внутри).
*   **SPA-ready:** конфиг Nginx с поддержкой Vue Router в history mode (`try_files … /index.html`), gzip и кешированием хешированных ассетов.
*   **Makefile** — автоматизация всех рутинных операций (установка, запуск, логи, npm-команды, **линт и тесты**).
*   **Frontend-only:** никаких Postgres/Redis/Queue — это чистый фронтенд-стартер. Если SPA общается с API, бэкенд живёт отдельным сервисом.

## 🤔 Нужен ли Nginx? (Node vs Nginx)

Короткий ответ: **в development — нет, в production — да.**

*   **Development:** используется встроенный dev-сервер **Vite** (на Node). Он даёт HMR, мгновенную пересборку модулей и удобную отладку. Заменять его на Nginx в dev бессмысленно.
*   **Production:** dev-сервер Vite использовать **нельзя** — он не предназначен для боевой нагрузки. Стандартный индустриальный подход: `npm run build` собирает статику в `dist/`, которую отдаёт **Nginx** — самый эффективный способ раздачи статических файлов (gzip, кеширование, нулевой оверхед Node-рантайма). Именно так делает большинство Vue/Vite-проектов.

> Можно было бы отдавать статику и через Node (например, `serve`), но Nginx — это стандарт де-факто для статики и легко расширяется (TLS, проксирование на API, rate limiting).

## 🧪 Линт и тесты — в CI, не в образе

Линт и юнит-тесты по умолчанию **не запускаются** внутри `nginx.Dockerfile`: образ собирается из уже проверенного кода, а `npm run lint` / `npm run test:unit` гоняются локально (`make npm-lint`, `make npm-test`) или в CI **до** сборки прод-образа. Это осознанное архитектурное решение — держать build-stage быстрым и предсказуемым.

## 📂 Структура проекта

*   `docker/` — Dockerfiles и конфигурационные файлы для Node и Nginx.
*   `docker-compose.yml` — Базовая конфигурация и разработка (Vite HMR).
*   `docker-compose.prod.yml` — Прод-конфигурация (для деплоя, без проброса портов).
*   `docker-compose.prod.local.yml` — Локальный запуск production-сборки.
*   `Makefile` — Главный пульт управления проектом.

## 🛠 Быстрый старт (Development)

1.  Создайте полноценный Vue-проект официальным скаффолдером:
    ```bash
    npm create vue@latest my-vue-app
    cd my-vue-app
    ```
    В интерактивном диалоге включите: **Vue Router**, **Pinia**, **Vitest (Unit Testing)**, **ESLint**, **Prettier**. TypeScript — по желанию.
2.  Скопируйте в корень проекта содержимое boilerplate (папку `docker/`, compose-файлы, `Makefile`, `.dockerignore`, `.env.docker`, `.env.production.example`).
3.  Создайте `.env`:
    ```bash
    cp .env.docker .env
    ```
4.  Запустите полную инициализацию:
    ```bash
    make setup
    ```
    Эта команда соберёт образ, запустит контейнер, установит зависимости и поднимет Vite dev-server.

## 💻 Основные команды (Makefile)

*   `make up` — Запустить проект в dev-режиме (Vite HMR на порту `5173`).
*   `make up-prod` — Запустить production-сборку локально (Nginx на порту `8060`).
*   `make down` — Остановить контейнеры.
*   `make setup` — Полная инициализация проекта.
*   `make npm-add PACKAGE=axios` — Установить npm-пакет в контейнере.
*   `make npm-build` — Собрать production-статику.
*   `make npm-lint` — Запустить ESLint (`npm run lint`).
*   `make npm-format` — Запустить Prettier (`npm run format`).
*   `make npm-test` — Запустить Vitest (`npm run test:unit`).
*   `make npm-type-check` — Проверка типов TypeScript (`npm run type-check`, если выбран TS).
*   `make shell-node` — Войти в консоль Node-контейнера.
*   `make info` — Показать информацию о портах и сервисах.
*   `make logs` — Просмотр логов всех сервисов.

## 🔗 Доступы (Default)

*   **Vite dev-server (HMR):** [http://localhost:5173](http://localhost:5173)
*   **Nginx (prod local):** [http://localhost:8060](http://localhost:8060)

---
*Подробная инструкция по установке и настройке находится в [SETUP.md](SETUP.md).*
