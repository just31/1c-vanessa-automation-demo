#!/usr/bin/env bash
set -e

# Очищаем возможные lock-файлы от предыдущих аварийных запусков
rm -f /tmp/.X99-lock /tmp/.X11-unix/X99

# Запускаем виртуальный X-сервер в фоне на дисплее :99
Xvfb :99 -screen 0 1920x1080x24 -ac +extension GLX +render -noreset &
XVFB_PID=$!

# Гарантированно завершаем фоновые процессы при выходе из скрипта
cleanup() {
    kill "$OPENBOX_PID" "$XVFB_PID" 2>/dev/null || true
}
trap cleanup EXIT

# Ждём реальной готовности X-сервера (до 10 секунд)
for _ in $(seq 1 50); do
    if xdpyinfo -display :99 >/dev/null 2>&1; then
        break
    fi
    sleep 0.2
done

# Запускаем лёгкий оконный менеджер openbox для корректной отрисовки модалок 1С
openbox &
OPENBOX_PID=$!
sleep 1

# Выполняем переданную команду без exec, чтобы сработал trap cleanup
"$@"
