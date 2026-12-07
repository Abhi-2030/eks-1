
pipeline {
    agent {
        node {
            label 'built-in'
            customWorkspace '/root/kk'
        }
    }

    environment {
        AWS_REGION  = 'ap-south-1'
        EKS_CLUSTER = 'devops'
        ECR_REPO    = 'gameoflife'
        APP_NAME    = 'gameoflife'
    }

    stages {

        stage('Clean Workspace') {
            steps {
                cleanWs()
            }
        }

        stage('Git Checkout') {
            steps {
                git branch: 'master',
                    url: 'https://github.com/Abhi-2030/games.git'

                sh '''
                ls -lh gameoflife.war
                ls -lh Dockerfile
                ls -lh k8s/
                '''
            }
        }

        stage('Create ECR Repository') {
            steps {
                script {
                    env.AWS_ACCOUNT_ID = sh(
                        script: 'aws sts get-caller-identity --query Account --output text',
                        returnStdout: true
                    ).trim()

                    env.ECR_URL = "${AWS_ACCOUNT_ID}.dkr.ecr.${AWS_REGION}.amazonaws.com"
                    env.IMAGE = "${ECR_URL}/${ECR_REPO}:${BUILD_NUMBER}"
                }

                sh '''
                if ! aws ecr describe-repositories \
                    --repository-names $ECR_REPO \
                    --region $AWS_REGION >/dev/null 2>&1
                then
                    aws ecr create-repository \
                        --repository-name $ECR_REPO \
                        --region $AWS_REGION
                else
                    echo "ECR repository already exists"
                fi
                '''
            }
        }

        stage('Docker Build') {
            steps {
                sh '''
                docker build -t ${APP_NAME}:${BUILD_NUMBER} .
                '''
            }
        }

        stage('ECR Login') {
            steps {
                sh '''
                aws ecr get-login-password --region $AWS_REGION |
                docker login --username AWS --password-stdin $ECR_URL
                '''
            }
        }

        stage('Push Image to ECR') {
            steps {
                sh '''
                docker tag ${APP_NAME}:${BUILD_NUMBER} ${IMAGE}
                docker push ${IMAGE}
                '''
            }
        }

        stage('Connect to EKS') {
            steps {
                sh '''
                aws eks update-kubeconfig \
                    --region $AWS_REGION \
                    --name $EKS_CLUSTER

                kubectl get nodes
                '''
            }
        }

        stage('Deploy to EKS') {
            steps {
                sh '''
                sed -i "s|IMAGE_PLACEHOLDER|${IMAGE}|g" k8s/deployment.yaml

                kubectl apply -f k8s/deployment.yaml
                kubectl apply -f k8s/service.yaml

                kubectl rollout status deployment/gameoflife --timeout=180s
                '''
            }
        }

        stage('Verify Deployment') {
            steps {
                sh '''
                kubectl get deployments
                kubectl get pods -o wide
                kubectl get svc gameoflife-service
                '''
            }
        }
    }

    post {
        success {
            echo 'Application successfully deployed to EKS!'
        }

        failure {
            echo 'Pipeline failed. Check Jenkins console output.'
        }

        always {
            sh '''
            if [ -n "$ECR_URL" ]; then
                docker logout "$ECR_URL" || true
            fi
            '''
        }
    }
}
