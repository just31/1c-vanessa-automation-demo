#!/usr/bin/env bash
set -e

# ==============================================================================
# Универсальный скрипт консольного запуска автотестов 1С (Vanessa Automation)
# Работает на локальном ПК, в Jenkins CI/CD и внутри headless Docker-контейнера.
#
# Использование:
#   ./tools/run_tests.sh                — запуск всех тестов
#   ./tools/run_tests.sh "Smoke"        — запуск тестов с тегом @Smoke
#   ./tools/run_tests.sh "E2E,Smoke"    — запуск тестов с тегами @E2E и @Smoke
#   ./tools/run_tests.sh && allure serve allure-results    — запуск тестов и формирование после отчета allure
# ==============================================================================

# 1. Автоматически определяем корень репозитория (на уровень выше папки tools/)
PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

# 2. Переменные окружения со значениями по умолчанию для локального ПК.
#    В Jenkins и Docker переопределяются через переменные среды (-e ...):
#    - MANAGER_USER: пользователь базы Менеджера (для пустой базы в Docker передаём "")
#    - CLIENT_CONN: полная строка подключения к клиентской базе (если не задана явно,
#      автоматически собирается как файловая File="$CLIENT_BASE";)
PLATFORM_BIN="${PLATFORM_BIN:-}"
if [ -z "$PLATFORM_BIN" ]; then
    PLATFORM_BIN="$(find /opt/1cv8/x86_64 -mindepth 2 -maxdepth 2 -type f -name '1cv8' -print 2>/dev/null | sort -V | tail -n 1)"
fi
if [ -z "$PLATFORM_BIN" ] || [ ! -x "$PLATFORM_BIN" ]; then
    echo "ERROR: Не найден исполняемый файл платформы 1С. Укажите его через PLATFORM_BIN." >&2
    exit 1
fi
export PLATFORM_BIN
MANAGER_BASE="${MANAGER_BASE:-/home/just8/Документы/InfoBase}"
MANAGER_USER="${MANAGER_USER-Администратор}"
CLIENT_BASE="${CLIENT_BASE:-/home/just8/Документы/InfoBase1}"
CLIENT_CONN="${CLIENT_CONN:-File=\"$CLIENT_BASE\";}"
VANESSA_EPF="${VANESSA_EPF:-/home/just8/Autotests/1С-Автоматизация/Vanessa/vanessa-automation.1.2.043.47/vanessa-automation/vanessa-automation.epf}"

TEMPLATE_PARAMS="$PROJECT_DIR/tools/VAParams.template.json"
VA_PARAMS="$PROJECT_DIR/tools/VAParams.json"

# 3. Генерируем рабочий tools/VAParams.json из шаблона:
#    - подставляем актуальные пути __PROJECT_DIR__ и строку подключения __CLIENT_CONN__
#      (поддерживает как файловый вариант File="...";, так и клиент-серверный Srvr="...";Ref="...";)
#    - если передан 1-й аргумент (список тегов через запятую), формируем JSON-массив СписокТеговОтбор
#    - Определяем динамически версию платформы из бинарника и подставляем её в `VAParams.json` (шаблон `VAParams.template.json` больше не хранит версию).
python3 - "$TEMPLATE_PARAMS" "$VA_PARAMS" "$PROJECT_DIR" "$CLIENT_CONN" "$1" << 'EOF'
import json, os, sys

template_path, out_path, project_dir, client_conn, tags_raw = sys.argv[1:6]

with open(template_path, "r", encoding="utf-8") as f:
    raw = f.read().replace("__PROJECT_DIR__", project_dir).replace("__CLIENT_CONN__", client_conn.replace('"', '\\"'))

data = json.loads(raw)

platform_bin = os.environ.get("PLATFORM_BIN")
if platform_bin and os.path.isfile(platform_bin):
    data["ВерсияПлатформы"] = os.path.basename(
        os.path.dirname(os.path.realpath(platform_bin))
    )

if tags_raw:
    data["СписокТеговОтбор"] = [t.strip() for t in tags_raw.split(",") if t.strip()]

with open(out_path, "w", encoding="utf-8") as f:
    json.dump(data, f, ensure_ascii=False, indent=2)
EOF

# 4. Предварительная зачистка:
#    - закрываем возможные зависшие процессы Клиента тестирования (по имени папки CLIENT_BASE)
#    - удаляем временные файлы активных сеансов (*.cdn) и прошлые результаты Allure
CLIENT_BASE_NAME="$(basename "$CLIENT_BASE")"
pkill -f "$CLIENT_BASE_NAME" 2>/dev/null || true
rm -f "$MANAGER_BASE"/*.cdn "$CLIENT_BASE"/*.cdn 2>/dev/null || true
mkdir -p "$PROJECT_DIR/allure-results"
rm -rf "$PROJECT_DIR/allure-results/"*

# 5. Формируем аргумент пользователя Менеджера тестирования (если MANAGER_USER не пустой)
USER_ARG=()
if [ -n "$MANAGER_USER" ]; then
    USER_ARG=(/N"$MANAGER_USER")
fi

# 6. Запускаем Менеджер тестирования 1С с обработкой Vanessa Automation в режиме StartFeaturePlayer
#    - WEBKIT_DISABLE_COMPOSITING_MODE=1 предотвращает артефакты рендера в Ubuntu Linux / Xvfb
#    - || true гарантирует, что скрипт дойдёт до финальной очистки даже при падении отдельных тестов
WEBKIT_DISABLE_COMPOSITING_MODE=1 "$PLATFORM_BIN" ENTERPRISE \
  /F"$MANAGER_BASE" \
  "${USER_ARG[@]}" \
  /TESTMANAGER \
  /DisableStartupDialogs \
  /Execute"$VANESSA_EPF" \
  /C"StartFeaturePlayer;VAParams=$VA_PARAMS" || true

# 7. Финальная зачистка процессов Клиента тестирования после завершения прогона
pkill -f "$CLIENT_BASE_NAME" 2>/dev/null || true

# 8. Проверка фактических статусов из Allure и возврат честного Exit Code для CI/CD и YouGile
python3 - "$PROJECT_DIR/allure-results" << 'EOF'
import glob, json, os, sys

results_dir = sys.argv[1]
files = glob.glob(os.path.join(results_dir, "*-result.json"))

if not files:
    print("ERROR: Файлы результатов Allure не найдены — прогон тестов не состоялся!")
    sys.exit(1)

counts = {"passed": 0, "failed": 0, "broken": 0, "skipped": 0}
for path in files:
    with open(path, "r", encoding="utf-8") as f:
        status = json.load(f).get("status", "broken")
        counts[status] = counts.get(status, 0) + 1

total = sum(counts.values())
print(f"Allure Summary: total={total}, passed={counts['passed']}, failed={counts['failed']}, broken={counts['broken']}, skipped={counts['skipped']}")

if counts["failed"] > 0 or counts["broken"] > 0:
    sys.exit(1)
EOF
