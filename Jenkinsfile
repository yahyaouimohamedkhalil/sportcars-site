pipeline {
    agent any

    environment {
        // Private registry running inside minikube (registry addon),
        // reachable as localhost:5000 from Docker and from the cluster nodes
        REGISTRY = 'localhost:5000'
        IMAGE    = "${REGISTRY}/sportcars-site"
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
        success {
            echo "Deployed ${IMAGE}:${BUILD_NUMBER} to Kubernetes"
        }
    }
}
