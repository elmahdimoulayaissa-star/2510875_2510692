pipeline {
    agent any

    options {
        timestamps()
        disableConcurrentBuilds()
    }

    environment {
        // Change this if you want a different Docker Hub repository name.
        DOCKERHUB_IMAGE = '2510875_2510692'
        APP_PORT = '8080'
    }

    stages {
        stage('Checkout') {
            steps {
                checkout scm
            }
        }

        stage('Test') {
            steps {
                // Uses Java 25 + Maven without requiring Maven on the Jenkins host.
                sh '''
                    docker run --rm \
                      -v "$WORKSPACE:/workspace" \
                      -w /workspace \
                      maven:3.9-eclipse-temurin-25 \
                      mvn -B test
                '''
            }
        }

        stage('Build Docker image') {
            steps {
                script {
                    env.IMAGE_NAME = "${env.DOCKERHUB_IMAGE}"
                }
                sh '''
                    docker build --pull \
                      --tag "$IMAGE_NAME:$BUILD_NUMBER" \
                      --tag "$IMAGE_NAME:latest" .
                '''
            }
        }

        stage('Push to Docker Hub') {
            steps {
                withCredentials([usernamePassword(
                    credentialsId: 'dockerhub-creds',
                    usernameVariable: 'DH_USER',
                    passwordVariable: 'DH_TOKEN'
                )]) {
                    sh '''
                        set +x
                        echo "$DH_TOKEN" | docker login --username "$DH_USER" --password-stdin
                        docker tag "$IMAGE_NAME:$BUILD_NUMBER" "$DH_USER/$IMAGE_NAME:$BUILD_NUMBER"
                        docker tag "$IMAGE_NAME:latest" "$DH_USER/$IMAGE_NAME:latest"
                        docker push "$DH_USER/$IMAGE_NAME:$BUILD_NUMBER"
                        docker push "$DH_USER/$IMAGE_NAME:latest"
                        docker logout
                    '''
                }
            }
        }

        stage('Deploy locally') {
            steps {
                withCredentials([usernamePassword(
                    credentialsId: 'dockerhub-creds',
                    usernameVariable: 'DH_USER',
                    passwordVariable: 'DH_TOKEN'
                )]) {
                    sh '''
                        set +x
                        echo "$DH_TOKEN" | docker login --username "$DH_USER" --password-stdin
                        export DOCKERHUB_USERNAME="$DH_USER"
                        export IMAGE_TAG="$BUILD_NUMBER"
                        export APP_PORT="$APP_PORT"

                        docker compose pull
                        docker compose up -d --remove-orphans
                        docker image prune -f
                        docker logout
                    '''
                }
            }
        }

        stage('Verify deployment') {
            steps {
                sh '''
                    echo "Waiting for the application to start..."
                    for attempt in $(seq 1 30); do
                        if docker ps --filter "name=springboot-app" --filter "status=running" | grep -q springboot-app; then
                            echo "Container is running."
                            docker ps --filter "name=springboot-app"
                            exit 0
                        fi
                        sleep 2
                    done
                    echo "Container did not reach running state."
                    docker logs springboot-app || true
                    exit 1
                '''
            }
        }
    }

    post {
        always {
            sh 'docker logout || true'
        }
    }
}
