# Автоматизация тестирования 1С:Предприятие 8.3 (Vanessa Automation + Allure)

Проект автоматизированного функционального и сквозного (E2E) тестирования конфигурации **«1С:Предприятие 8.3 (Демонстрационное приложение)»** с использованием BDD-фреймворка **Vanessa Automation**, модульной архитектуры `@ExportScenarios`, генерацией отчётов **Allure**, CI/CD в **Jenkins** и AI-assisted разработкой через **MCP-сервер**.

## Стек технологий
* **ОС и инструменты:** Ubuntu Linux, Bash, VS Code (`Cucumber Gherkin Full Support`, `Language 1C BSL`)
* **Платформа и БД:** 1С:Предприятие 8.3 (файловый и клиент-серверный режимы: кластер серверов `ragent`/`rmngr`/`rphost`, CLI-управление `ras`/`rac`, СУБД `PostgreSQL 18.3` сборка 1С)
* **Фреймворк тестирования:** Vanessa Automation (BDD / TurboGherkin, `@ExportScenarios`)
* **Контейнеризация и Headless:** Docker / Docker Compose (`Ubuntu 24.04`, `Xvfb :99`, `openbox`, `ImageMagick`, `OneScript 2.2.0`, `vanessa-runner 3.0.2`)
* **CI/CD, API и отчётность:** Jenkins (`Declarative Pipeline`), Allure Report (`--single-file`, скриншоты ошибок), утилиты на OneScript (BSL) для парсинга Allure и smoke-проверки REST API (`HTTPСоединение` + JSON)
* **AI-assisted разработка:** VS Code + GitHub Copilot + встроенный MCP-сервер Vanessa Automation (`client_mcp` / `AddIn.WebTransport.mcp`), проектные инструкции `.github/copilot-instructions.md` (стандарты BSL, OneScript, SQL, YAxUnit, сверок данных и защиты от `False Positive`)

## Демонстрация работы CI/CD (Видео)
Запись полного цикла запуска автотестов из **Jenkins Pipeline** в двух режимах (**Docker Headless** и **Host**) с формированием интерактивного отчёта **Allure**:

* 👉 **[Смотреть видео-демо запуска в Jenkins (Docker & Host) и отчёта Allure (Google Диск)](https://drive.google.com/file/d/1ITMAftebCPcsfATUk9xVxxD5BvMjvKPm/view?usp=drive_link)**

**Что показано на записи:**
1. **Запуск в режиме `DOCKER` (Headless `Xvfb :99`):** выбор параметров `RUN_MODE=DOCKER` и `RUN_TAGS=ALL`, полностью фоновый прогон сценариев без всплывающих окон на рабочем столе и проверка лога консоли (`Allure Summary: passed, failed=0, broken=0`).
2. **Запуск в режиме `HOST`:** демонстрация живого взаимодействия Менеджера тестирования и Клиента тестирования 1С на экране Ubuntu при выполнении `@E2E` и `@Smoke` сценариев.
3. **Отчётность Allure в Jenkins:** публикация интерактивного отчёта со вложенными шагами `@ExportScenarios`, вложениями и скриншотами ошибок.

## Структура проекта

```text
Project/
├── .github/
│   └── copilot-instructions.md          # Правила архитектуры, BSL, OneScript, SQL, сверок и Anti-False-Positive
│
├── docker/                              # Автономный headless-стенд 1С + Vanessa Automation
│   ├── Dockerfile                       # Сборка образа Ubuntu 24.04 + Xvfb + OneScript + vanessa-runner
│   ├── docker-compose.pg.yml            # Клиент-серверный контур: Сервер 1С 8.3 + PostgreSQL 18.3
│   ├── entrypoint.sh                    # Инициализация виртуального дисплея Xvfb :99 и openbox
│   └── DOCKER_SETUP.md                  # Пошаговая документация сборки, лицензирования и запуска в Docker
│
├── features/                            # Бизнес-сценарии тестов (.feature), сгруппированные по модулям
│   ├── nsi/                             # Нормативно-справочная информация (Справочники)
│   │   └── create_counterparty.feature  # Создание контрагента с уникальным именем (@Smoke)
│   └── sales/                           # Закупки, заказы, продажи и взаиморасчёты
│       ├── e2e_order_flow.feature           # E2E: Поступление -> Заказ -> Продажа -> Остаток (@Regression @E2E)
│       ├── e2e_payment_flow.feature         # E2E: Продажа -> Поступление денег -> Сверка долга (@Regression @E2E)
│       ├── negative_stock_check.feature     # Негативный тест: запрет продажи при нехватке (@Regression @Negative)
│       ├── negative_empty_sale.feature      # Негативный тест: запрет продажи без строк товаров (@Regression @Negative)
│       └── negative_required_fields.feature # Параметризованный тест обязательных реквизитов (@Regression @Negative)
│
├── libraries/                           # Библиотеки переиспользуемых шагов (@ExportScenarios, аналог Page Object)
│   ├── nsi/
│   │   └── Контрагенты.feature          # Шаги работы со справочником «Контрагенты»
│   ├── sales/
│   │   └── Документы.feature            # Шаги проведения документов (поступление, заказ, продажа, оплата) и проверки ошибок
│   └── reports/
│       └── Отчеты.feature               # Шаги формирования отчётов («Остатки товаров», «Взаиморасчеты») и чтения ячеек
│
├── examples/                            # Эталонные BDD-сценарии для типовых и отраслевых конфигураций 1С (портфолио)
│   └── typical_configs/
│       ├── bp_vat_and_osv_check.feature           # 1С:БП — проверка проводок Дт/Кт, НДС 20% и отчёта ОСВ
│       ├── ut_reserve_and_discount_check.feature  # 1С:УТ — защита резервов и округление скидок
│       ├── zup_salary_and_ndfl_check.feature      # 1С:ЗУП — расчёт оклада, отклонений, НДФЛ и расчётного листка
│       ├── fintech_pif_scha_and_repo_check.feature # 1С:УК (Финтех) — закрытие опердня ПИФ, расчёт СЧА/пая, РЕПО и XBRL
│       └── gkh_meters_and_billing_check.feature   # 1С:ЖКХ — расчёт квартплаты по счётчикам, проводка БП и сверка квитанции ЕПД
│
├── tools/                               # Конфигурация и скрипты консольного запуска (CI/CD)
│   ├── VAParams.template.json           # Шаблон параметров Vanessa Automation (файловый и клиент-серверный)
│   ├── VAParams.json                    # Рабочий конфиг запуска (генерируется динамически)
│   ├── run_tests.sh                     # Bash-скрипт запуска тестов с автоопределением релиза 1С и проверкой Allure
│   ├── parse_allure.os                  # OneScript (BSL) утилита парсинга JSON-отчётов Allure и подсчёта метрик прогона
│   └── api_smoke_check.os               # OneScript (BSL) утилита smoke-проверки REST API (HTTPСоединение, POST JSON, валидация ответа)
│
├── allure-results/                      # Сырые результаты прогона и скриншоты (не версионируется в Git)
├── Jenkinsfile                          # Declarative Pipeline для параметризованного запуска (DOCKER / HOST)
├── .gitignore                           # Исключения для временных файлов, отчётов, логов, дистрибутивов и .vscode/mcp.json
└── README.md                            # Документация проекта
```

## Принципы архитектуры
1. **Модульность (`@ExportScenarios`):** UI-взаимодействие с формами 1С инкапсулировано в каталоге `libraries/`. Бизнес-сценарии в `features/` описывают только логику проверки.
2. **Рекурсивная загрузка:** Vanessa Automation автоматически сканирует все вложенные подпапки внутри `features/` и `libraries/`, формируя иерархию пакетов в отчёте Allure.
3. **Изоляция данных и окружения:**
   * Тестовые контрагенты и банковские счета создаются с динамической меткой времени `Формат(ТекущаяДата(), "ДФ=ггггММддЧЧммсс")`.
   * Негативные сценарии закрывают несохранённые документы без записи в БД и прикрепляют скриншоты (`@screenshot`).
   * В `run_tests.sh` реализована предварительная и финальная зачистка процессов `TestClient`, поддержка как файловой (`File=...;`), так и клиент-серверной (`Srvr=...;Ref=...;`) строк подключения, а также валидация фактических статусов из JSON-файлов Allure с возвратом честного exit code для CI/CD.
4. **Самодокументируемость сценариев и параметризация (`Scenario Outline`):**
   * Каждый `.feature`-файл начинается с блока комментариев `# Бизнес-смысл сценария`, описывающего проверяемую логику учётной системы 1С и ожидаемый итог.
   * Для однотипных проверок с разными наборами данных используется параметризация (`Структура сценария:` + таблица `Примеры:`), избавляющая от дублирования кода.

## AI-Assisted разработка автотестов (Copilot + MCP)

В проекте настроена связка **GitHub Copilot (VS Code Agent Mode)** и встроенного **MCP-сервера Vanessa Automation** для инспекции форм 1С в реальном времени и генерации тестов по стандартам репозитория:

1. **Проектные стандарты (`.github/copilot-instructions.md`):** задают разделение на `features/` и `libraries/` (`@ExportScenarios`), стандарты встроенного языка 1С (разделение клиентского и серверного контекстов), кроссплатформенный OneScript для Ubuntu Linux, оптимизацию запросов 1С / PostgreSQL, практики сверок данных (`reconciliation`), модульного тестирования (`YAxUnit`), обязательную защиту от ложноположительных (`False Positive`) прогонов и правило проверки синтаксиса TurboGherkin по исходникам Ванессы (`Source-First`).
2. **Инспекция живой базы по MCP:** в базу Менеджера тестирования установлено расширение `client_mcp` (`AddIn.WebTransport.mcp`), поднимающее локальный HTTP-сервер (`http://127.0.0.1:9874/mcp`). Локальный конфиг `.vscode/mcp.json` исключён из версионирования через `.gitignore`.
3. **Рабочий пайплайн генерации теста:** при открытых сеансах Менеджера тестирования и Клиента тестирования 1С агент анализирует элементы активной формы (`get_form_analysis`), проверяет отсутствие дублей в `libraries/`, формирует экспортные шаги и бизнес-сценарий в `features/`, после чего валидирует полный прогон сценария в изолированном Docker-контейнере с проверкой длительности и вложенных `sub-steps` в Allure.

## Варианты запуска тестов

1. **Локальный запуск (Ubuntu Linux):**
   ```bash
   ./tools/run_tests.sh          # все сценарии
   ./tools/run_tests.sh "Smoke"  # фильтрация по тегу (или списку "E2E,Smoke")
   ```
2. **Автономный запуск в Docker (Headless Xvfb, файловая база):**
   ```bash
   docker run --rm --hostname 1c-ci-runner -v "$PWD:/workspace" \
     1c-vanessa-headless:licensed ./tools/run_tests.sh
   ```
   Подробная инструкция по сборке образа, активации лицензии и восстановлению эталонной базы `.dt` описана в [DOCKER_SETUP.md](docker/DOCKER_SETUP.md).

3. **Клиент-серверный запуск (Сервер 1С 8.3 + PostgreSQL 18.3 в Docker Compose):**
   ```bash
   # Поднятие инфраструктуры в фоне (PostgreSQL 18.3 + кластер 1С + загрузка 1cv8.dt)
   docker compose -f docker/docker-compose.pg.yml up -d
   until docker logs 1c-server-test 2>&1 | grep -q "READY!"; do sleep 2; done

   # Динамический запуск нужного набора тестов ("Smoke", "E2E" или без аргумента — все тесты)
   docker compose -f docker/docker-compose.pg.yml exec -w /workspace \
     -e CLIENT_CONN='Srvr="1c-ci-runner";Ref="test_ib";' \
     1c-server ./tools/run_tests.sh "Smoke"

   # Остановка стенда и очистка временных томов PostgreSQL
   docker compose -f docker/docker-compose.pg.yml down -v
   ```
   Стенд поднимает пропатченный PostgreSQL 1C и кластер серверов 1С (`ragent` + `ras`), создаёт базу через CLI-утилиту `rac`, восстанавливает эталонный слепок `.dt` и позволяет динамически прогонять любые наборы тестов по строке подключения `Srvr="1c-ci-runner";Ref="test_ib";`.

4. **Генерация автономного HTML-отчёта (для артефактов CI/CD):**
   ```bash
   sudo chown -R "$(id -u):$(id -g)" allure-results
   allure generate allure-results --clean --single-file -o allure-report
   ```

## Запуск автотестов через CI/CD (Jenkins Pipeline)
Конфигурация конвейера описана как код в файле [Jenkinsfile](Jenkinsfile) и поддерживает запуск тестов через **Build with Parameters** в **двух режимах** (`RUN_MODE`):

* **`DOCKER` (режим по умолчанию):** полностью автономный фоновый прогон внутри headless-контейнера `1c-vanessa-headless:licensed` (`Xvfb :99` + `openbox`) без всплывающих окон на рабочем столе и с автоматической изоляцией базы (`--rm`).
* **`HOST` (локальный режим):** запуск напрямую на хосте с визуальным отображением окон Менеджера тестирования и Клиента 1С на экране Ubuntu.

Также перед запуском доступен выбор набора сценариев (`RUN_TAGS`: `ALL`, `Smoke`, `E2E`, `Regression`, `Negative`, `E2E,Smoke`). После завершения прогона пайплайн автоматически корректирует права на папку `allure-results` без `sudo`, проверяет фактические статусы тестов по результатам Allure и публикует интерактивный отчёт в карточке сборки Jenkins.
