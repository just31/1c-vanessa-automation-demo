# ==============================================================================
# Автономный Docker-образ для запуска автотестов 1С:Предприятие 8.3 (Headless)
# Стек: Ubuntu 24.04 LTS + Xvfb + openbox + OneScript 2.2.0 + vanessa-runner 3.0.2
# ==============================================================================
FROM ubuntu:24.04

# Базовые переменные окружения:
# - DEBIAN_FRONTEND=noninteractive: отключает интерактивные диалоги apt при сборке
# - LANG / LC_ALL=ru_RU.UTF-8: русская локаль (обязательна для кириллицы в 1С, Gherkin и Allure)
# - DISPLAY=:99: виртуальный X-дисплей, на котором Xvfb будет отрисовывать окна 1С
# - ONESCRIPT_VERSION / ONESCRIPT_HOME: версия и каталог установки движка OneScript
ENV DEBIAN_FRONTEND=noninteractive \
    LANG=ru_RU.UTF-8 \
    LC_ALL=ru_RU.UTF-8 \
    DISPLAY=:99 \
    ONESCRIPT_VERSION=2.2.0 \
    ONESCRIPT_HOME=/opt/onescript

# ------------------------------------------------------------------------------
# 1. Установка системных зависимостей, Xvfb, openbox, ImageMagick и библиотек 1С
# ------------------------------------------------------------------------------
# - locales, fonts-liberation: русская локаль и базовые шрифты для корректного рендера форм
# - curl, wget, unzip, python3: утилиты загрузки архивов и генерации VAParams.json
# - iproute2 (/sbin/ip): обязателен — платформа 1С вызывает его при старте для проверки сети
# - xvfb, openbox, x11-utils: виртуальный монитор (:99) и лёгкий оконный менеджер для модалок 1С
# - imagemagick (import -window root): снятие скриншотов экрана при ошибках и по тегу @screenshot
# - libgtk-3-0, libgsf, libglib, libx*, libicu74, libglu1-mesa: системные библиотеки клиента 1С
# - Временный репозиторий Ubuntu 22.04 (jammy): ставим WebKitGTK 4.0 и libsoup 2.4, с которыми
#   слинкована платформа 1С 8.3 (в Ubuntu 24.04 по умолчанию идёт несовместимая версия 4.1)
RUN set -e \
    && apt-get update \
    && apt-get install -y --no-install-recommends \
        locales ca-certificates curl wget unzip python3 iproute2 iputils-ping \
        xvfb openbox x11-utils imagemagick \
        libgtk-3-0 libgsf-1-114 libglib2.0-0 libfontconfig1 libfreetype6 \
        libx11-6 libxext6 libxrender1 libxtst6 libxi6 libicu74 libglu1-mesa \
        fonts-liberation \
    && echo "deb http://archive.ubuntu.com/ubuntu jammy main universe" > /etc/apt/sources.list.d/jammy-webkit.list \
    && apt-get update \
    && apt-get install -y --no-install-recommends \
        libwebkit2gtk-4.0-37 libjavascriptcoregtk-4.0-18 libsoup2.4-1 \
    && rm -f /etc/apt/sources.list.d/jammy-webkit.list \
    && locale-gen ru_RU.UTF-8 \
    && rm -rf /var/lib/apt/lists/*

# ------------------------------------------------------------------------------
# 2. Установка OneScript (2.2.0) и пакетного менеджера/раннера vanessa-runner (3.0.2)
# ------------------------------------------------------------------------------
# Используем wrapper-скрипты вместо символических ссылок (ln -s), чтобы бинарники
# oscript и opm запускались из своего реального каталога /opt/onescript и корректно
# находили относительные пути к внутренним библиотекам (../lib/opm/src/cmd/opm.os)
RUN set -e \
    && wget -q "https://github.com/EvilBeaver/OneScript/releases/download/v${ONESCRIPT_VERSION}/OneScript-${ONESCRIPT_VERSION}-linux-x64.zip" -O /tmp/onescript.zip \
    && mkdir -p "${ONESCRIPT_HOME}" \
    && unzip -q /tmp/onescript.zip -d "${ONESCRIPT_HOME}" \
    && rm -f /tmp/onescript.zip \
    && OSCRIPT_BIN="$(find "${ONESCRIPT_HOME}" -type f -name 'oscript' | head -n 1)" \
    && OPM_BIN="$(find "${ONESCRIPT_HOME}" -type f -name 'opm' | head -n 1)" \
    && test -n "${OSCRIPT_BIN}" && test -n "${OPM_BIN}" \
    && chmod +x "${OSCRIPT_BIN}" "${OPM_BIN}" \
    && printf '#!/usr/bin/env bash\nexec "%s" "$@"\n' "${OSCRIPT_BIN}" > /usr/local/bin/oscript \
    && printf '#!/usr/bin/env bash\nexec "%s" "$@"\n' "${OPM_BIN}" > /usr/local/bin/opm \
    && chmod +x /usr/local/bin/oscript /usr/local/bin/opm \
    && opm install vanessa-runner@3.0.2 \
    && VRUNNER_BIN="$(find /root /opt /usr -type f -name 'vrunner' 2>/dev/null | head -n 1)" \
    && test -n "${VRUNNER_BIN}" \
    && chmod +x "${VRUNNER_BIN}" \
    && printf '#!/usr/bin/env bash\nexec "%s" "$@"\n' "${VRUNNER_BIN}" > /usr/local/bin/vrunner \
    && chmod +x /usr/local/bin/vrunner \
    && vrunner --version

# ------------------------------------------------------------------------------
# 3. Автономная установка 1С:Предприятие, Vanessa Automation и разворачивание баз
# ------------------------------------------------------------------------------
# Перед сборкой положите в каталог docker/distr/ (добавлен в .gitignore):
#   1) Инсталлятор платформы 1С для Linux x64 (setup-full-<version>-x86_64.run)
#   2) Архив релиза Vanessa Automation (vanessa-automation.x.x.x.zip)
#   3) Актуальную выгрузку клиентской базы (1cv8.dt) со всеми правами и тестовыми данными
#
# Внутри контейнера создаются:
#   - /opt/vanessa/vanessa-automation/vanessa-automation.epf: обработка Vanessa
#     в исходной папке архива, рядом с которой находятся необходимые ресурсы
#   - /opt/bases/manager_ib: пустая техническая база для Менеджера тестирования (Vanessa)
#   - /opt/bases/test_ib: пустая база, восстанавливаемая из 1cv8.dt после активации лицензии
# В конце слой /tmp/distr полностью удаляется, чтобы не раздувать размер финального образа
COPY docker/distr/ /tmp/distr/
RUN set -e \
    && mkdir -p /opt/vanessa /opt/bases \
    && INSTALLER="$(find /tmp/distr -maxdepth 1 -type f -name '*.run' | head -n 1)" \
    && echo "[DEBUG] INSTALLER=${INSTALLER:-NOT_FOUND}" \
    && test -n "${INSTALLER}" \
    && chmod +x "${INSTALLER}" \
    && "${INSTALLER}" --mode unattended --enable-components server,client_full,ru \
    && VANESSA_ARCHIVE="$(find /tmp/distr -maxdepth 1 -type f -name 'vanessa*.zip' | head -n 1)" \
    && echo "[DEBUG] VANESSA_ARCHIVE=${VANESSA_ARCHIVE:-NOT_FOUND}" \
    && test -n "${VANESSA_ARCHIVE}" \
    && python3 -c 'import sys, zipfile; zipfile.ZipFile(sys.argv[1]).extractall(sys.argv[2])' "${VANESSA_ARCHIVE}" /opt/vanessa \
    && VA_EPF="$(find /opt/vanessa -type f -name 'vanessa-automation.epf' | head -n 1)" \
    && echo "[DEBUG] VA_EPF=${VA_EPF:-NOT_FOUND}" \
    && test -n "${VA_EPF}" \
    && BIN_1C="$(find /opt/1cv8 -type f -name '1cv8' | head -n 1)" \
    && echo "[DEBUG] BIN_1C=${BIN_1C:-NOT_FOUND}" \
    && test -n "${BIN_1C}" \
    && RELEASE_DIR="$(dirname "${BIN_1C}")" \
    && ln -sfn "${RELEASE_DIR}" /opt/1cv8/current \
    && mkdir -p /opt/1cv8/conf "${RELEASE_DIR}/conf" \
    && printf '\nDisableUnsafeActionProtection=.*\n' >> /opt/1cv8/conf/conf.cfg \
    && printf '\nDisableUnsafeActionProtection=.*\n' >> "${RELEASE_DIR}/conf/conf.cfg" \
    && PLATFORM_LIBSTDCXX="$(ldconfig -p | awk '$1 == "libstdc++.so.6" { print $NF; exit }')" \
    && echo "[DEBUG] PLATFORM_LIBSTDCXX=${PLATFORM_LIBSTDCXX:-NOT_FOUND}" \
    && test -n "${PLATFORM_LIBSTDCXX}" \
    && ln -sf "${PLATFORM_LIBSTDCXX}" "$(dirname "${BIN_1C}")/libstdc++.so.6" \
    && echo "[DEBUG] Creating /opt/bases/manager_ib..." \
    && xvfb-run -a "${BIN_1C}" CREATEINFOBASE File="/opt/bases/manager_ib" \
    && ls -la /opt/bases/manager_ib \
    && test -f /tmp/distr/1cv8.dt \
    && echo "[DEBUG] Creating /opt/bases/test_ib..." \
    && xvfb-run -a "${BIN_1C}" CREATEINFOBASE File="/opt/bases/test_ib" \
    && ls -la /opt/bases/test_ib \
    && rm -rf /tmp/distr

# ------------------------------------------------------------------------------
# 4. Переменные окружения для автоматического запуска тестов внутри контейнера
# ------------------------------------------------------------------------------
# Скрипт tools/run_tests.sh при старте внутри Docker автоматически подхватывает эти
# пути вместо локальных дефолтов и подставляет их в VAParams.json:
# - PLATFORM_BIN: путь к установленному в образе толстому клиенту 1cv8
# - MANAGER_BASE: путь к пустой базе Менеджера тестирования (/opt/bases/manager_ib)
# - MANAGER_USER: пустое значение (в пустой manager_ib нет списка пользователей)
# - CLIENT_BASE: путь к клиентской базе (/opt/bases/test_ib; восстановить после активации лицензии)
# - VANESSA_EPF: обработка Vanessa в исходной папке рядом с зависимыми ресурсами
ENV PLATFORM_BIN="/opt/1cv8/current/1cv8" \
    MANAGER_BASE="/opt/bases/manager_ib" \
    MANAGER_USER="" \
    CLIENT_BASE="/opt/bases/test_ib" \
    VANESSA_EPF="/opt/vanessa/vanessa-automation/vanessa-automation.epf"

# ------------------------------------------------------------------------------
# 5. Рабочая директория проекта и точка входа (запуск Xvfb + openbox)
# ------------------------------------------------------------------------------
# При запуске контейнера сюда монтируется корень репозитория с тестами: -v "$PWD:/workspace"
WORKDIR /workspace

COPY docker/entrypoint.sh /usr/local/bin/entrypoint.sh
RUN chmod +x /usr/local/bin/entrypoint.sh

ENTRYPOINT ["/usr/local/bin/entrypoint.sh"]

# ==============================================================================
# ШПАРГАЛКА ПО СБОРКЕ И ЗАПУСКУ:
#
# 1. Сборка базового «чистого» образа (без привязки к лицензии):
#    docker build -t 1c-vanessa-headless:latest -f docker/Dockerfile .
#
# 2. Первичная активация комьюнити-лицензии (выполняется один раз) и фиксация в образ:
#    - --name 1c-lic-setup: временное имя контейнера, чтобы затем сохранить его в образ
#    - --hostname 1c-ci-runner: фиксированное имя хоста (лицензия 1С привязывается к нему,
#      поэтому при всех дальнейших запусках нужно указывать точно такой же --hostname)
#    - --entrypoint /bin/bash: временно обходим entrypoint.sh (который уводит вывод в Xvfb :99),
#      чтобы окно 1С открылось прямо на экране вашего рабочего стола
#    - -e DISPLAY=$DISPLAY -v /tmp/.X11-unix:/tmp/.X11-unix: проброс X-сервера хоста для GUI 1С
#    - 1c-vanessa-headless:latest /opt/1cv8/current/1cv8:
#      запуск бинарника клиента 1С внутри контейнера на базе собранного образа.
#      После получения/активации лицензии закройте окно 1С, и контейнер остановится.
#    - docker commit ...: сохраняет состояние контейнера вместе с файлом лицензии в новый
#      готовый тег 1c-vanessa-headless:licensed и удаляет временный контейнер.
#    - перед запуском нужно разрешить локальные подключения командой xhost +local:docker (и не забыть вернуть xhost -local:docker после завершения)
#
#    xhost +local:docker
#    docker run -it --name 1c-lic-setup --hostname 1c-ci-runner \
#      --entrypoint /bin/bash \
#      -e DISPLAY="$DISPLAY" \
#      -v /tmp/.X11-unix:/tmp/.X11-unix \
#      1c-vanessa-headless:latest \
#      -c 'WEBKIT_DISABLE_COMPOSITING_MODE=1 /opt/1cv8/current/1cv8 ENTERPRISE /F"/opt/bases/manager_ib"'
#    docker commit \
#      --change 'ENTRYPOINT ["/usr/local/bin/entrypoint.sh"]' \
#      --change 'CMD []' \
#      --change 'ENV DISPLAY=:99' \
#      1c-lic-setup 1c-vanessa-headless:licensed \
#      && docker rm 1c-lic-setup
#    xhost -local:docker
#
#    Восстановление тестовой базы после активации лицензии:
#    docker run --name 1c-db-setup --hostname 1c-ci-runner \
#      --entrypoint /bin/bash \
#      -v "$PWD/docker/distr/1cv8.dt:/tmp/1cv8.dt:ro" \
#      1c-vanessa-headless:licensed \
#      -c 'xvfb-run -a /opt/1cv8/current/1cv8 DESIGNER /F/opt/bases/test_ib /RestoreIB /tmp/1cv8.dt'
#    docker commit \
#      --change 'ENTRYPOINT ["/usr/local/bin/entrypoint.sh"]' \
#      --change 'CMD []' \
#      --change 'ENV DISPLAY=:99' \
#      1c-db-setup 1c-vanessa-headless:licensed \
#      && docker rm 1c-db-setup
#
# 3. Автономный запуск автотестов в фоне (Headless через Xvfb :99):
#    - --rm: автоматически удаляет контейнер после завершения тестов
#    - --hostname 1c-ci-runner: то же имя хоста, на которое была активирована лицензия
#    - -v "$PWD:/workspace": монтирует текущую папку проекта с тестами внутрь контейнера
#    - 1c-vanessa-headless:licensed ./tools/run_tests.sh:
#      запускает образ с активированной лицензией; entrypoint.sh поднимает Xvfb :99
#      и openbox, после чего передаёт управление скрипту ./tools/run_tests.sh
#
#    docker run --rm --hostname 1c-ci-runner -v "$PWD:/workspace" \
#      1c-vanessa-headless:licensed ./tools/run_tests.sh
# ==============================================================================