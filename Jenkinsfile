pipeline {
    agent any

    options {
        disableConcurrentBuilds()
    }

    triggers {
        pollSCM('H/2 * * * *')
    }

    environment {
        IMAGE_NAME     = 'shopcalc-130'
        CONTAINER_NAME = 'shopcalc-130'
        HOST_PORT      = '8130'
        CONTAINER_PORT = '8080'
        REG_NO         = 'FA23-BCS-130'
    }

    stages {
        stage('Build') {
            steps {
                echo "Building ShopCalc (Build #${env.BUILD_NUMBER})..."
                sh 'mvn -B clean compile'
            }
        }

        stage('Test') {
            steps {
                echo 'Running JUnit tests...'
                sh 'mvn -B test'
            }
            post {
                always {
                    junit allowEmptyResults: true, testResults: 'target/surefire-reports/*.xml'
                }
            }
        }

        stage('Package') {
            steps {
                echo 'Packaging JAR artifact...'
                sh 'mvn -B -DskipTests package'
                archiveArtifacts artifacts: 'target/shopcalc.jar', fingerprint: true
            }
        }

        stage('Docker Image Build') {
            steps {
                echo "Building Docker image ${env.IMAGE_NAME}:${env.BUILD_NUMBER}..."
                sh 'docker build -t "${IMAGE_NAME}:${BUILD_NUMBER}" .'
            }
        }

        stage('Manual Approval') {
            steps {
                timeout(time: 10, unit: 'MINUTES') {
                    input message: "Approve deployment of ${env.IMAGE_NAME}:${env.BUILD_NUMBER} to port ${env.HOST_PORT}?",
                          ok: 'Deploy'
                }
            }
        }

        stage('Deploy') {
            steps {
                echo "Deploying ${env.IMAGE_NAME}:${env.BUILD_NUMBER} as container ${env.CONTAINER_NAME} on port ${env.HOST_PORT}:${env.CONTAINER_PORT}..."
                sh '''
                    set -e
                    docker rm -f "${CONTAINER_NAME}" >/dev/null 2>&1 || true
                    docker run -d \
                        --name "${CONTAINER_NAME}" \
                        --restart unless-stopped \
                        -p "${HOST_PORT}:${CONTAINER_PORT}" \
                        -e "REG_NO=${REG_NO}" \
                        "${IMAGE_NAME}:${BUILD_NUMBER}"
                '''
            }
        }

        stage('Smoke Test') {
            steps {
                echo "Running smoke tests against http://127.0.0.1:${env.HOST_PORT}..."
                sh '''
                    set -e

                    # Wait up to 30 seconds for the container to become healthy
                    HEALTH_OK=0
                    for i in $(seq 1 15); do
                        if curl -fsS "http://127.0.0.1:${HOST_PORT}/health" >/dev/null 2>&1; then
                            HEALTH_OK=1
                            break
                        fi
                        echo "Waiting for ShopCalc startup (${i}/15)..."
                        sleep 2
                    done

                    if [ "${HEALTH_OK}" -ne 1 ]; then
                        echo "ERROR: ShopCalc did not become healthy on port ${HOST_PORT}."
                        docker logs "${CONTAINER_NAME}" || true
                        exit 1
                    fi

                    # Smoke test 1: /score?x=5 -> 30
                    ACTUAL_5="$(curl -fsS "http://127.0.0.1:${HOST_PORT}/score?x=5" | tr -d '[:space:]')"
                    echo "GET /score?x=5 -> '${ACTUAL_5}' (expected '30')"
                    if [ "${ACTUAL_5}" != "30" ]; then
                        echo "ERROR: Smoke test failed for x=5. Expected 30, got '${ACTUAL_5}'."
                        exit 1
                    fi

                    # Smoke test 2: /score?x=7 -> 42
                    ACTUAL_7="$(curl -fsS "http://127.0.0.1:${HOST_PORT}/score?x=7" | tr -d '[:space:]')"
                    echo "GET /score?x=7 -> '${ACTUAL_7}' (expected '42')"
                    if [ "${ACTUAL_7}" != "42" ]; then
                        echo "ERROR: Smoke test failed for x=7. Expected 42, got '${ACTUAL_7}'."
                        exit 1
                    fi

                    echo "All smoke tests passed."
                '''
            }
        }
    }

    post {
        success {
            echo "SUCCESS: ShopCalc build #${env.BUILD_NUMBER} (${env.IMAGE_NAME}:${env.BUILD_NUMBER}) deployed and verified on port ${env.HOST_PORT}."
        }
        failure {
            echo "FAILURE: ShopCalc pipeline build #${env.BUILD_NUMBER} failed. Check the stage logs above for details."
        }
        aborted {
            echo "ABORTED: ShopCalc pipeline build #${env.BUILD_NUMBER} was aborted or timed out awaiting approval."
        }
        always {
            echo 'Cleaning up unused (dangling) Docker images...'
            sh 'docker image prune -f || true'
        }
    }
}
