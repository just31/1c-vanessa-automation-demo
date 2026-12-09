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

# Генерируем рабочий VAParams.json из шаблона с актуальными путями и при наличии 1-го аргумента добавляем массив СписокТеговОтбор
python3 - "$TEMPLATE_PARAMS" "$VA_PARAMS" "$PROJECT_DIR" "$CLIENT_BASE" "$1" << 'EOF'
import json, sys

template_path, out_path, project_dir, client_base, tags_raw = sys.argv[1:6]

with open(template_path, "r", encoding="utf-8") as f:
    raw = f.read().replace("__PROJECT_DIR__", project_dir).replace("__CLIENT_BASE__", client_base)

data = json.loads(raw)

if tags_raw:
    data["СписокТеговОтбор"] = [t.strip() for t in tags_raw.split(",") if t.strip()]

with open(out_path, "w", encoding="utf-8") as f:
    json.dump(data, f, ensure_ascii=False, indent=2)
EOF

pkill -f "InfoBase1" 2>/dev/null || true
rm -rf "$PROJECT_DIR/allure-results/"*

WEBKIT_DISABLE_COMPOSITING_MODE=1 "$PLATFORM_BIN" ENTERPRISE \
  /F"$MANAGER_BASE" \
  /N"Администратор" \
  /TESTMANAGER \
  /DisableStartupDialogs \
  /Execute"$VANESSA_EPF" \
  /C"StartFeaturePlayer;VAParams=$VA_PARAMS" || true

pkill -f "InfoBase1" 2>/dev/null || true
