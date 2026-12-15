# Базовый образ Ubuntu 24.04 LTS — стабильная основа для headless-окружения и запуска 1С / OneScript
FROM ubuntu:24.04

# Отключаем интерактивные запросы apt при установке пакетов, задаём русскую локаль UTF-8
# и фиксируем виртуальный X-дисплей :99 для работы графического клиента 1С без физического монитора
ENV DEBIAN_FRONTEND=noninteractive \
    LANG=ru_RU.UTF-8 \
    LC_ALL=ru_RU.UTF-8 \
    DISPLAY=:99 \
    ONESCRIPT_VERSION=2.2.0 \
    ONESCRIPT_HOME=/opt/onescript

# 1. Устанавливаем системные утилиты, локаль, Xvfb, openbox, ImageMagick и графические/системные библиотеки
RUN set -e \
    && apt-get update \
    && apt-get install -y --no-install-recommends \
        locales \
        ca-certificates \
        curl \
        wget \
        unzip \
        python3 \
        iproute2 \
        xvfb \
        openbox \
        x11-utils \
        imagemagick \
        libwebkit2gtk-4.1-0 \
        libgtk-3-0 \
        libgsf-1-114 \
        libglib2.0-0 \
        libfontconfig1 \
        libfreetype6 \
        libx11-6 \
        libxext6 \
        libxrender1 \
        libxtst6 \
        libxi6 \
        libicu74 \
        libglu1-mesa \
        fonts-liberation \
    && locale-gen ru_RU.UTF-8 \
    && rm -rf /var/lib/apt/lists/*

# 2. Скачиваем и распаковываем OneScript (Linux x64 zip), настраиваем oscript и opm через wrapper-скрипты
# (wrapper сохраняет реальный путь к бинарнику, чтобы opm корректно находил ../lib/opm/src/cmd/opm.os)
RUN set -e \
    && wget -q "https://github.com/EvilBeaver/OneScript/releases/download/v${ONESCRIPT_VERSION}/OneScript-${ONESCRIPT_VERSION}-linux-x64.zip" -O /tmp/onescript.zip \
    && mkdir -p "${ONESCRIPT_HOME}" \
    && unzip -q /tmp/onescript.zip -d "${ONESCRIPT_HOME}" \
    && rm -f /tmp/onescript.zip \
    && OSCRIPT_BIN="$(find "${ONESCRIPT_HOME}" -type f -name 'oscript' | head -n 1)" \
    && OPM_BIN="$(find "${ONESCRIPT_HOME}" -type f -name 'opm' | head -n 1)" \
    && test -n "${OSCRIPT_BIN}" \
    && chmod +x "${OSCRIPT_BIN}" \
    && printf '#!/usr/bin/env bash\nexec "%s" "$@"\n' "${OSCRIPT_BIN}" > /usr/local/bin/oscript \
    && chmod +x /usr/local/bin/oscript \
    && if [ -n "${OPM_BIN}" ]; then \
           chmod +x "${OPM_BIN}"; \
           printf '#!/usr/bin/env bash\nexec "%s" "$@"\n' "${OPM_BIN}" > /usr/local/bin/opm; \
           chmod +x /usr/local/bin/opm; \
       fi

# 3. Устанавливаем vanessa-runner (vrunner) совместимой с OneScript 2.2.0 версии 3.0.2
RUN set -e \
    && opm install vanessa-runner@3.0.2 \
    && VRUNNER_BIN="$(find /root /opt /usr -type f -name 'vrunner' 2>/dev/null | head -n 1)" \
    && test -n "${VRUNNER_BIN}" \
    && VRUNNER_DIR="$(dirname "${VRUNNER_BIN}")" \
    && for cmd in vrunner vanessa-runner vrunner-mcp; do \
           if [ -f "${VRUNNER_DIR}/${cmd}" ]; then \
               chmod +x "${VRUNNER_DIR}/${cmd}"; \
               ln -sf "${VRUNNER_DIR}/${cmd}" "/usr/local/bin/${cmd}"; \
           fi; \
       done \
    && vrunner --version

# 4. Задаём рабочую директорию проекта / репозитория автотестов внутри контейнера
WORKDIR /workspace

# 5. Копируем entrypoint.sh, который поднимет Xvfb, openbox и запустит переданную команду (например, vrunner)
COPY docker/entrypoint.sh /usr/local/bin/entrypoint.sh
RUN chmod +x /usr/local/bin/entrypoint.sh

ENTRYPOINT ["/usr/local/bin/entrypoint.sh"]

# Сборка образа:
# docker build -t 1c-vanessa-headless:latest -f docker/Dockerfile .