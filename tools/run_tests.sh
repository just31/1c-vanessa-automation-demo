#!/usr/bin/env bash
set -e

# Автоматически определяем корень репозитория (на уровень выше папки tools/)
PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

# Переменные окружения с дефолтными значениями для локального ПК (в Jenkins переопределяются через env)
PLATFORM_BIN="${PLATFORM_BIN:-/opt/1cv8/x86_64/8.3.27.2342/1cv8}"
MANAGER_BASE="${MANAGER_BASE:-/home/just8/Документы/InfoBase}"
CLIENT_BASE="${CLIENT_BASE:-/home/just8/Документы/InfoBase1}"
VANESSA_EPF="${VANESSA_EPF:-/home/just8/Autotests/1С-Автоматизация/Vanessa/vanessa-automation.1.2.043.47/vanessa-automation/vanessa-automation.epf}"

TEMPLATE_PARAMS="$PROJECT_DIR/tools/VAParams.template.json"
VA_PARAMS="$PROJECT_DIR/tools/VAParams.json"

# Генерируем рабочий VAParams.json из шаблона с актуальными путями
sed -e "s|__PROJECT_DIR__|$PROJECT_DIR|g" \
    -e "s|__CLIENT_BASE__|$CLIENT_BASE|g" \
    "$TEMPLATE_PARAMS" > "$VA_PARAMS"

# Опциональный фильтр по тегам из 1-го аргумента скрипта (например: ./tools/run_tests.sh "E2E;Smoke")
TAGS_ARG=""
if [ -n "$1" ]; then
  TAGS_ARG=";СписокТеговОтбор=$1"
fi

pkill -f "InfoBase1" 2>/dev/null || true
rm -rf "$PROJECT_DIR/allure-results/"*

WEBKIT_DISABLE_COMPOSITING_MODE=1 "$PLATFORM_BIN" ENTERPRISE \
  /F"$MANAGER_BASE" \
  /N"Администратор" \
  /TESTMANAGER \
  /DisableStartupDialogs \
  /Execute"$VANESSA_EPF" \
  /C"StartFeaturePlayer;VAParams=$VA_PARAMS$TAGS_ARG" || true

pkill -f "InfoBase1" 2>/dev/null || true
