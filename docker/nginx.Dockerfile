# ==============================================================================
# Многоэтапный образ Nginx — Alpine (Vue + Vite, production)
# ==============================================================================
# Назначение:
# - Production: собирает SPA через Vite (npm run build) и отдаёт статику dist/
#   через Nginx как самодостаточный immutable-образ.
#
# Context: корень проекта (.)
# Stages:
#   frontend-build — сборка статики Vite (npm run build → /app/dist)
#   nginx-base     — общая база Nginx + SPA-конфиг
#   production     — финальный immutable-образ со статикой внутри
# ==============================================================================

# ==============================================================================
# Сборка статики через Vite
# ==============================================================================
FROM node:24-alpine AS frontend-build

WORKDIR /app

# Устанавливаем зависимости отдельным слоем для лучшего кеширования
COPY package*.json ./
RUN if [ -f package-lock.json ]; then npm ci; else npm install; fi

# Копируем проект и собираем production-ассеты в /app/dist
COPY . ./
RUN npm run build


# ==============================================================================
# Базовый образ Nginx
# ==============================================================================
FROM nginx:1.29-alpine AS nginx-base

WORKDIR /usr/share/nginx/html

# Удаляем дефолтный конфиг и подставляем SPA-конфиг Vue
RUN rm -f /etc/nginx/conf.d/default.conf
COPY docker/nginx/conf.d/vue.conf /etc/nginx/conf.d/default.conf


# ==============================================================================
# Production образ: статика dist/ внутри контейнера
# ==============================================================================
FROM nginx-base AS production

# Очищаем дефолтную статику Nginx
RUN rm -rf /usr/share/nginx/html/*

# Подкладываем собранную статику Vite
COPY --from=frontend-build /app/dist /usr/share/nginx/html

# Финальные безопасные права на чтение публичных файлов
RUN set -eux; \
    find /usr/share/nginx/html -type d -exec chmod 755 {} \;; \
    find /usr/share/nginx/html -type f -exec chmod 644 {} \;

CMD ["nginx", "-g", "daemon off;"]
