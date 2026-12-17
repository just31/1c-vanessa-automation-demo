pipeline {
    agent any

    parameters {
        choice(
            name: 'RUN_MODE',
            choices: ['DOCKER', 'HOST'],
            description: 'Режим запуска: DOCKER (автономный headless Xvfb :99) или HOST (на экране Ubuntu)'
        )
        choice(
            name: 'RUN_TAGS',
            choices: ['ALL', 'E2E', 'Regression', 'Smoke', 'Negative', 'E2E,Smoke'],
            description: 'Какие тесты запустить (ALL — все сценарии)'
        )
    }

    environment {
        DOCKER_IMAGE = '1c-vanessa-headless:licensed'
        PLATFORM_BIN = '/opt/1cv8/x86_64/8.3.27.2342/1cv8'
        MANAGER_BASE = '/home/just8/Документы/InfoBase'
        CLIENT_BASE  = '/home/just8/Документы/InfoBase1'
        VANESSA_EPF  = '/home/just8/Autotests/1С-Автоматизация/Vanessa/vanessa-automation.1.2.043.47/vanessa-automation/vanessa-automation.epf'
    }

    stages {
        stage('Запуск автотестов 1С (Vanessa Automation)') {
            steps {
                script {
                    def tagsArg = (params.RUN_TAGS == 'ALL') ? '' : params.RUN_TAGS
                    sh 'chmod +x tools/run_tests.sh'

                    if (params.RUN_MODE == 'DOCKER') {
                        sh """
                            set +e
                            docker run --rm --hostname 1c-ci-runner \\
                              -v "\${WORKSPACE}:/workspace" \\
                              ${env.DOCKER_IMAGE} ./tools/run_tests.sh '${tagsArg}'
                            TEST_EXIT=\$?

                            # Возвращаем владельца allure-results пользователю Jenkins без sudo
                            docker run --rm -v "\${WORKSPACE}:/workspace" \\
                              --entrypoint /bin/bash ${env.DOCKER_IMAGE} \\
                              -c "chown -R \$(id -u):\$(id -g) /workspace/allure-results 2>/dev/null || true"

                            exit \$TEST_EXIT
                        """
                    } else {
                        sh "./tools/run_tests.sh '${tagsArg}'"
                    }
                }
            }
        }
    }

    post {
        always {
            allure([
                includeProperties: false,
                jdk: '',
                properties: [],
                reportBuildPolicy: 'ALWAYS',
                results: [[path: 'allure-results']]
            ])
        }
    }
}
