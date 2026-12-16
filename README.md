# Автоматизация тестирования 1С:Предприятие 8.3 (Vanessa Automation + Allure)

Проект автоматизированного функционального и сквозного (E2E) тестирования конфигурации **«1С:Предприятие 8.3 (Демонстрационное приложение)»** с использованием BDD-фреймворка **Vanessa Automation**, модульной архитектуры `@ExportScenarios`, генерацией отчётов **Allure**, CI/CD в **Jenkins** и AI-assisted разработкой через **MCP-сервер**.

## Стек технологий
* **ОС и инструменты:** Ubuntu Linux, Bash, VS Code (`Cucumber Gherkin Full Support`, `Language 1C BSL`)
* **Платформа и БД:** 1С:Предприятие 8.3 (Толстый клиент, режим `/TESTMANAGER` + Клиент тестирования)
* **Фреймворк тестирования:** Vanessa Automation (BDD / TurboGherkin, `@ExportScenarios`)
* **Контейнеризация и Headless:** Docker (`Ubuntu 24.04`, `Xvfb :99`, `openbox`, `ImageMagick`, `OneScript 2.2.0`, `vanessa-runner 3.0.2`)
* **CI/CD и отчётность:** Jenkins (`Declarative Pipeline`), Allure Report (`--single-file`, скриншоты ошибок)
* **AI-assisted разработка:** VS Code + GitHub Copilot + MCP-сервер Vanessa Automation, встроенный MCP-сервер Vanessa Automation (`client_mcp` / `AddIn.WebTransport.mcp`), проектные инструкции `.github/copilot-instructions.md` (стандарты BSL, OneScript, SQL, YAxUnit и сверок данных)


## Демонстрация работы CI/CD (Видео)

Короткая запись запуска автотестов из **Jenkins Pipeline** с выбором тегов, прогоном сценариев в **1С:Предприятие 8.3 (Vanessa Automation)** и формированием отчёта **Allure** со скриншотами:

* **[Смотреть видео-демо запуска в Jenkins и отчёта Allure (Google Диск)](https://drive.google.com/file/d/1wQg0q0inEByLh2IXOFHJfOoHnHo-iYMr/view?usp=sharing)**

Что показано на записи:
1. Запуск параметризованной сборки (`Build with Parameters`) в Jenkins с выбором набора тегов.
2. Автоматический старт Менеджера тестирования и Клиента тестирования 1С, выполнение сквозного (`@E2E`) и негативного (`@Negative`) сценариев.
3. Публикация интерактивного отчёта **Allure** в сборке Jenkins со вложенными шагами `@ExportScenarios` и скриншотами ошибок.

## Структура проекта

```text
Project/
├── .github/
│   └── copilot-instructions.md          # Правила архитектуры, BSL, OneScript, SQL и сверок для ИИ-агента
│
├── features/                            # Бизнес-сценарии тестов (.feature), сгруппированные по модулям
│   ├── nsi/                             # Нормативно-справочная информация (Справочники)
│   │   └── create_counterparty.feature  # Создание контрагента с уникальным именем (@Smoke)
│   └── sales/                           # Закупки, заказы и продажи
│       ├── e2e_order_flow.feature       # E2E: Поступление -> Заказ -> Продажа -> Остаток (@Regression @E2E)
│       ├── negative_stock_check.feature # Негативный тест: запрет продажи при нехватке (@Regression @Negative)
│       └── negative_empty_sale.feature  # Негативный тест: запрет продажи без строк товаров (@Regression @Negative)
│
├── libraries/                           # Библиотеки переиспользуемых шагов (@ExportScenarios, аналог Page Object)
│   ├── nsi/
│   │   └── Контрагенты.feature          # Шаги работы со справочником «Контрагенты»
│   ├── sales/
│   │   └── Документы.feature            # Шаги проведения документов и проверки ошибок продаж
│   └── reports/
│       └── Отчеты.feature               # Шаги формирования отчёта «Остатки товаров» и чтения ячеек
│
├── tools/                               # Конфигурация и скрипты консольного запуска (CI/CD)
│   ├── VAParams.json                    # Параметры Vanessa Automation (пути, порт TestClient, теги, Allure)
│   └── run_tests.sh                     # Bash-скрипт запуска тестов из терминала с очисткой процессов
│
├── allure-results/                      # Сырые результаты прогона и скриншоты (не версионируется в Git)
├── Jenkinsfile                          # Declarative Pipeline для параметризованного запуска в Jenkins
├── .gitignore                           # Исключения для временных файлов, отчётов, логов и .vscode/mcp.json
└── README.md                            # Документация проекта
```

## Принципы архитектуры
1. **Модульность (`@ExportScenarios`):** UI-взаимодействие с формами 1С инкапсулировано в каталоге `libraries/`. Бизнес-сценарии в `features/` описывают только логику проверки.
2. **Рекурсивная загрузка:** Vanessa Automation автоматически сканирует все вложенные подпапки внутри `features/` и `libraries/`, формируя иерархию пакетов в отчёте Allure.
3. **Изоляция данных и окружения:**
   * Тестовые контрагенты создаются с динамической меткой времени `Формат(ТекущаяДата(), "ДФ=ггггММддЧЧммсс")`.
   * Негативные сценарии закрывают несохранённые документы без записи в БД и прикрепляют скриншоты (`@screenshot`).
   * В `run_tests.sh` реализована предварительная и финальная зачистка процессов `TestClient`.

## AI-Assisted разработка автотестов (Copilot + MCP)

В проекте настроена связка **GitHub Copilot (VS Code Agent Mode)** и встроенного **MCP-сервера Vanessa Automation** для инспекции форм 1С в реальном времени и генерации тестов по стандартам репозитория:

1. **Проектные стандарты (`.github/copilot-instructions.md`):** задают разделение на `features/` и `libraries/` (`@ExportScenarios`), стандарты встроенного языка 1С (разделение клиентского и серверного контекстов), кроссплатформенный OneScript для Ubuntu Linux, оптимизацию запросов 1С / PostgreSQL и практики сверок данных (`reconciliation`) / модульного тестирования (`YAxUnit`).
2. **Инспекция живой базы по MCP:** в базу Менеджера тестирования установлено расширение `client_mcp` (`AddIn.WebTransport.mcp`), поднимающее локальный HTTP-сервер (`http://127.0.0.1:9874/mcp`). Локальный конфиг `.vscode/mcp.json` исключён из версионирования через `.gitignore`.
3. **Рабочий пайплайн генерации теста:** при открытых сеансах Менеджера тестирования и Клиента тестирования 1С агент анализирует элементы активной формы (`get_form_analysis`), проверяет отсутствие дублей в `libraries/`, формирует экспортные шаги и бизнес-сценарий в `features/`, после чего валидирует его через запуск в Ванессе (`run_scenario`).

## Варианты запуска тестов

1. **Локальный запуск (Ubuntu Linux):**
   ```bash
   ./tools/run_tests.sh          # все сценарии
   ./tools/run_tests.sh "Smoke"  # фильтрация по тегу (или списку "E2E,Smoke")
   ```
2. **Автономный запуск в Docker (Headless Xvfb):**
   ```bash
   docker run --rm --hostname 1c-ci-runner -v "\$PWD:/workspace" \
     1c-vanessa-headless:licensed ./tools/run_tests.sh
   ```
   Подробная инструкция по сборке образа, активации лицензии и восстановлению эталонной базы `.dt` описана в [DOCKER_SETUP.md](docker/DOCKER_SETUP.md).

### 3. Генерация автономного HTML-отчёта (для артефактов CI/CD)
```bash
allure generate allure-results --clean --single-file -o allure-report
```
