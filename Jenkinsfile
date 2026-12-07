
pipeline {
    agent {
        node {
            label 'built-in'
            customWorkspace '/var/jenkins_home/kk'
        }
    }

    environment {
        AWS_REGION  = 'ap-south-1'
        EKS_CLUSTER = 'devops'
        ECR_REPO    = 'gameoflife'
        APP_NAME    = 'gameoflife'
        S3_BUCKET   = 'gameoflife-java21'
        AWS_PAGER = ''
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
            url: 'https://github.com/Abhi-2030/eks-1.git'

        sh '''
            echo "Checking repository files..."

            ls -la
            ls -la k8s/

            test -f gameoflife.war
            test -f Dockerfile
            test -f k8s/deployment.yaml
            test -f k8s/service.yaml
        '''
    }
}

        stage('Upload WAR to S3') {
            steps {
                sh '''
                    echo "Uploading WAR file to S3..."

                    aws s3 cp gameoflife.war \
                        s3://${S3_BUCKET}/gameoflife.war \
                        --region ${AWS_REGION}

                    echo "WAR file uploaded successfully."
                '''
            }
        }

        stage('Get AWS Account ID') {
            steps {
                script {
                    env.AWS_ACCOUNT_ID = sh(
                        script: 'aws sts get-caller-identity --query Account --output text',
                        returnStdout: true
                    ).trim()

                    env.ECR_URL = "${AWS_ACCOUNT_ID}.dkr.ecr.${AWS_REGION}.amazonaws.com"
                    env.IMAGE = "${ECR_URL}/${ECR_REPO}:${BUILD_NUMBER}"
                }
            }
        }

        stage('Create ECR Repository') {
            steps {
                sh '''
                    if ! aws ecr describe-repositories \
                        --repository-names ${ECR_REPO} \
                        --region ${AWS_REGION} >/dev/null 2>&1
                    then
                        echo "Creating ECR repository..."

                        aws ecr create-repository \
                            --repository-name ${ECR_REPO} \
                            --region ${AWS_REGION}
                    else
                        echo "ECR repository already exists."
                    fi
                '''
            }
        }

        stage('Docker Build') {
            steps {
                sh '''
                    echo "Building Docker image..."

                    docker build -t ${APP_NAME}:${BUILD_NUMBER} .
                '''
            }
        }

        stage('ECR Login') {
            steps {
                sh '''
                    aws ecr get-login-password --region ${AWS_REGION} |
                    docker login --username AWS --password-stdin ${ECR_URL}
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
         stage('Update Kubeconfig') {
            steps {
                sh '''
                    aws eks update-kubeconfig \
                    --region $AWS_REGION \
                    --name $EKS_CLUSTER

                    kubectl get nodes
                '''
            }
        }
      stage('Check AWS Identity') {
    steps {
        sh '''
            echo "Checking AWS identity..."
            aws sts get-caller-identity

            echo "Checking EKS token generation..."
            aws eks get-token \
                --region ap-south-1 \
                --cluster-name devops \
                --query 'status.expirationTimestamp' \
                --output text
        '''
    }
}
        
        stage('Deploy to EKS') {
            steps {
                sh '''
                    echo "Updating Kubernetes image..."

                    sed -i "s|IMAGE_PLACEHOLDER|${IMAGE}|g" \
                        k8s/deployment.yaml

                    echo "Applying Kubernetes manifests..."

                    kubectl apply -f k8s/deployment.yaml
                    kubectl apply -f k8s/service.yaml

                    kubectl rollout status deployment/gameoflife \
                        --timeout=180s
                '''
            }
        }

        stage('Verify Deployment') {
            steps {
                sh '''
                    echo "Deployment status:"
                    kubectl get deployments

                    echo "Pods and worker nodes:"
                    kubectl get pods -o wide

                    echo "Service status:"
                    kubectl get svc gameoflife-service
                '''
            }
        }
    }

    post {
        success {
            echo 'Game of Life successfully deployed to AWS EKS!'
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
