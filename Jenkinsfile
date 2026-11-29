pipeline {
    agent any

    environment {
        // Username + access token stored in Jenkins (Manage Jenkins > Credentials)
        DOCKERHUB = credentials('docker-hub-credentials')
        IMAGE     = "${DOCKERHUB_USR}/sportcars-site"
    }

    options {
        timestamps()
    }

    stages {
        stage('Checkout') {
            steps {
                checkout scm
            }
        }

        stage('Tests') {
            steps {
                sh 'npm install'
                sh 'npm test'
            }
        }

        stage('Docker build') {
            steps {
                sh "docker build -t ${IMAGE}:${BUILD_NUMBER} -t ${IMAGE}:latest ."
            }
        }

        stage('Docker push') {
            steps {
                sh 'echo "$DOCKERHUB_PSW" | docker login -u "$DOCKERHUB_USR" --password-stdin'
                sh "docker push ${IMAGE}:${BUILD_NUMBER}"
                sh "docker push ${IMAGE}:latest"
            }
        }

        stage('Deploy to Kubernetes') {
            steps {
                withCredentials([file(credentialsId: 'kubeconfig', variable: 'KUBECONFIG')]) {
                    // The secret is created once by hand, so only the app manifest is applied here
                    sh 'kubectl apply -f k8s/deployment.yaml'
                    sh "kubectl set image deployment/sportcars sportcars=${IMAGE}:${BUILD_NUMBER}"
                    sh 'kubectl rollout status deployment/sportcars --timeout=180s'
                }
            }
        }
    }

    post {
        always {
            sh 'docker logout || true'
        }
        success {
            echo "Deployed ${IMAGE}:${BUILD_NUMBER} to Kubernetes"
        }
    }
}
