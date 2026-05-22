pipeline {
    agent any

    environment {
        IMAGE_NAME     = "devops-ci-cd-demo"
        IMAGE_TAG      = "${BUILD_NUMBER}"
        REGISTRY       = "your-dockerhub-username"   // ← update this
        CONTAINER_NAME = "flask-app"
        APP_PORT       = "5000"
    }

    stages {

        stage('Checkout') {
            steps {
                echo "Checking out source code..."
                checkout scm
            }
        }

        stage('Install & Test') {
            steps {
                echo "Installing dependencies and running tests..."
                sh '''
                    python3 -m venv venv
                    . venv/bin/activate
                    pip install --quiet -r requirements.txt
                    pytest tests/ -v --tb=short
                '''
            }
            post {
                failure {
                    echo "Tests failed — aborting pipeline."
                }
            }
        }

        stage('Build Docker Image') {
            steps {
                echo "Building optimized multi-stage Docker image..."
                sh "docker build -t ${REGISTRY}/${IMAGE_NAME}:${IMAGE_TAG} ."
                sh "docker tag ${REGISTRY}/${IMAGE_NAME}:${IMAGE_TAG} ${REGISTRY}/${IMAGE_NAME}:latest"
            }
        }

        stage('Security Scan') {
            steps {
                echo "Running container image security scan..."
                // Replace with trivy or snyk if installed:
                // sh "trivy image --exit-code 1 --severity HIGH,CRITICAL ${REGISTRY}/${IMAGE_NAME}:${IMAGE_TAG}"
                echo "Scan step placeholder — integrate Trivy/Snyk here"
            }
        }

        stage('Push to Registry') {
            steps {
                echo "Pushing image to Docker registry..."
                withCredentials([usernamePassword(
                    credentialsId: 'dockerhub-credentials',
                    usernameVariable: 'DOCKER_USER',
                    passwordVariable: 'DOCKER_PASS'
                )]) {
                    sh '''
                        echo "$DOCKER_PASS" | docker login -u "$DOCKER_USER" --password-stdin
                        docker push ${REGISTRY}/${IMAGE_NAME}:${IMAGE_TAG}
                        docker push ${REGISTRY}/${IMAGE_NAME}:latest
                    '''
                }
            }
        }

        stage('Deploy to Staging') {
            steps {
                echo "Deploying to staging environment..."
                sh '''
                    docker stop ${CONTAINER_NAME}-staging || true
                    docker rm   ${CONTAINER_NAME}-staging || true
                    docker pull ${REGISTRY}/${IMAGE_NAME}:${IMAGE_TAG}
                    docker run -d \
                        --name ${CONTAINER_NAME}-staging \
                        --restart unless-stopped \
                        -p 5001:${APP_PORT} \
                        -e ENV=staging \
                        -e APP_VERSION=${IMAGE_TAG} \
                        ${REGISTRY}/${IMAGE_NAME}:${IMAGE_TAG}
                '''
            }
        }

        stage('Smoke Test') {
            steps {
                echo "Running smoke test against staging..."
                sh '''
                    sleep 5
                    curl -f http://localhost:5001/health || exit 1
                    curl -f http://localhost:5001/ready  || exit 1
                    echo "Smoke tests passed."
                '''
            }
        }

        stage('Approval Gate') {
            steps {
                input message: "Staging looks good. Promote to production?", ok: "Deploy to Production"
            }
        }

        stage('Deploy to Production') {
            steps {
                echo "Deploying to production..."
                sh '''
                    docker stop ${CONTAINER_NAME}-prod || true
                    docker rm   ${CONTAINER_NAME}-prod || true
                    docker run -d \
                        --name ${CONTAINER_NAME}-prod \
                        --restart unless-stopped \
                        -p ${APP_PORT}:${APP_PORT} \
                        -e ENV=production \
                        -e APP_VERSION=${IMAGE_TAG} \
                        ${REGISTRY}/${IMAGE_NAME}:${IMAGE_TAG}
                '''
                echo "Production deployment complete — version ${IMAGE_TAG}"
            }
        }
    }

    post {
        success {
            echo "Pipeline completed successfully. Image: ${REGISTRY}/${IMAGE_NAME}:${IMAGE_TAG}"
        }
        failure {
            echo "Pipeline failed at stage. Check logs above."
        }
        always {
            sh "docker image prune -f || true"
        }
    }
}
