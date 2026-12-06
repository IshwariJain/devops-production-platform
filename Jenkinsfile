pipeline {
    agent any

    options {
        disableConcurrentBuilds()
    }

    parameters {
        booleanParam(
            name: 'DEPLOY_TO_EKS',
            defaultValue: false,
            description: 'Deploy the validated image to AWS EKS'
        )
    }

    environment {
        APP_NAME = 'devops-flask-app'
        TEST_CONTAINER = 'devops-flask-runtime-test'
        AWS_DEFAULT_REGION = 'ap-south-1'
        EKS_CLUSTER_NAME = 'devops-production-eks'
        K8S_NAMESPACE = 'default'
        HELM_RELEASE = 'devops-platform'
    }

    stages {
        stage('Checkout Verification') {
            steps {
                sh '''
                    echo "===== Pipeline Workspace ====="
                    pwd

                    echo "===== Repository Files ====="
                    ls -la

                    echo "===== Latest Commit ====="
                    git log -1 --oneline
                '''
            }
        }

        stage('Build Information') {
            steps {
                script {
                    env.GIT_SHA = sh(
                        script: 'git rev-parse --short HEAD',
                        returnStdout: true
                    ).trim()
                }

                sh '''
                    echo "===== Build Information ====="
                    echo "Jenkins Build Number: $BUILD_NUMBER"
                    echo "Git SHA: $GIT_SHA"
                    echo "Application Name: $APP_NAME"
                '''
            }
        }

        stage('Test') {
            steps {
                sh './scripts/run_tests.sh'
            }
        }

        stage('PostgreSQL Integration Tests') {
            steps {
                sh './scripts/run_db_ci_tests.sh'
            }
        }

        stage('Docker Build') {
            steps {
                sh '''
                    echo "===== Building Docker Image ====="
                    echo "Build Number Tag: $BUILD_NUMBER"
                    echo "Git SHA Tag: $GIT_SHA"

                    docker build \
                        -t $APP_NAME:$BUILD_NUMBER \
                        -t $APP_NAME:$GIT_SHA \
                        ./app
                '''
            }
        }

        stage('Image Validation') {
            steps {
                sh '''
                    echo "===== Validating Docker Images ====="
                    echo "GIT_SHA in validation stage: $GIT_SHA"

                    docker image inspect $APP_NAME:$BUILD_NUMBER
                    docker image inspect $APP_NAME:$GIT_SHA
                '''
            }
        }

        stage('Runtime Prerequisites') {
            steps {
                sh '''
                    echo "===== Checking Runtime Prerequisites ====="

                    if ! docker network inspect ci-network >/dev/null 2>&1; then
                        echo "ERROR: Required Docker network 'ci-network' does not exist"
                        exit 1
                    fi

                    echo "Docker network 'ci-network' exists"
                '''
            }
        }

        stage('Runtime Validation') {
            steps {
                sh '''
                    echo "===== Runtime Validation ====="

                    docker rm -f $TEST_CONTAINER 2>/dev/null || true

                    docker run -d \
                        --name $TEST_CONTAINER \
                        --network ci-network \
                        $APP_NAME:$BUILD_NUMBER

                    echo "Waiting for application health check..."

                    for i in 1 2 3 4 5 6; do
                        STATUS=$(docker inspect \
                            --format='{{.State.Health.Status}}' \
                            $TEST_CONTAINER)

                        echo "Health status: $STATUS"

                        if [ "$STATUS" = "healthy" ]; then
                            echo "Docker health check passed"

                            echo "===== Running HTTP Smoke Test ====="

                            curl --fail --silent --show-error \
                                http://$TEST_CONTAINER:5000/health

                            echo ""
                            echo "HTTP smoke test passed"
                            exit 0
                        fi

                        if [ "$STATUS" = "unhealthy" ]; then
                            echo "Runtime validation failed"
                            docker logs $TEST_CONTAINER
                            exit 1
                        fi

                        sleep 5
                    done

                    echo "Timed out waiting for healthy container"
                    docker logs $TEST_CONTAINER
                    exit 1
                '''
            }

            post {
                always {
                    sh '''
                        echo "===== Cleaning Up Runtime Test Container ====="
                        docker rm -f $TEST_CONTAINER 2>/dev/null || true
                    '''
                }
            }
        }

        stage('Push to AWS ECR') {
            steps {
                withCredentials([
                    usernamePassword(
                        credentialsId: 'aws-ecr-credentials',
                        usernameVariable: 'AWS_ACCESS_KEY_ID',
                        passwordVariable: 'AWS_SECRET_ACCESS_KEY'
                    )
                ]) {
                    sh '''#!/usr/bin/bash
                        set -euo pipefail

                        echo "===== AWS Identity Verification ====="

                        aws sts get-caller-identity \
                            --query Arn \
                            --output text

                        echo "===== ECR Repository ====="

                        AWS_ACCOUNT_ID=$(aws sts get-caller-identity \
                            --query Account --output text)

                        ECR_REGISTRY="$AWS_ACCOUNT_ID.dkr.ecr.$AWS_DEFAULT_REGION.amazonaws.com"
                        ECR_REPOSITORY="$ECR_REGISTRY/$APP_NAME"

                        echo "===== Login to AWS ECR ====="

                        aws ecr get-login-password \
                            --region "$AWS_DEFAULT_REGION" |
                            docker login \
                                --username AWS \
                                --password-stdin "$ECR_REGISTRY"

                        echo "===== Tag Docker Images ====="

                        docker tag \
                            "$APP_NAME:$BUILD_NUMBER" \
                            "$ECR_REPOSITORY:$BUILD_NUMBER"

                        docker tag \
                            "$APP_NAME:$GIT_SHA" \
                            "$ECR_REPOSITORY:$GIT_SHA"

                        echo "===== Push Images to AWS ECR ====="

                        docker push "$ECR_REPOSITORY:$BUILD_NUMBER"
                        docker push "$ECR_REPOSITORY:$GIT_SHA"

                        echo "===== ECR Push Successful ====="
                    '''
                }
            }
        }

        stage('Deploy to AWS EKS') {
            when {
                expression { return params.DEPLOY_TO_EKS }
            }

            steps {
                withCredentials([
                    usernamePassword(
                        credentialsId: 'aws-ecr-credentials',
                        usernameVariable: 'AWS_ACCESS_KEY_ID',
                        passwordVariable: 'AWS_SECRET_ACCESS_KEY'
                    )
                ]) {
                    sh '''#!/usr/bin/bash
                        set -euo pipefail
                        umask 077

                        KUBE_DIR=$(mktemp -d)
                        export KUBECONFIG="$KUBE_DIR/config"
                        trap 'rm -rf "$KUBE_DIR"' EXIT

                        echo "===== Verify AWS Identity ====="

                        AWS_ARN=$(aws sts get-caller-identity                             --query Arn --output text)

                        echo "$AWS_ARN"

                        if [ "$AWS_ARN" != "arn:aws:iam::929040508159:user/devops-jenkins-ci-cd" ]; then
                            echo "ERROR: Unexpected AWS identity"
                            exit 1
                        fi

                        AWS_ACCOUNT_ID=$(aws sts get-caller-identity                             --query Account --output text)

                        ECR_REPOSITORY="$AWS_ACCOUNT_ID.dkr.ecr.$AWS_DEFAULT_REGION.amazonaws.com/$APP_NAME"

                        echo "===== Authenticate with EKS ====="

                        aws eks update-kubeconfig                             --name "$EKS_CLUSTER_NAME"                             --region "$AWS_DEFAULT_REGION"                             --kubeconfig "$KUBECONFIG"                             --alias devops-eks

                        echo "===== Verify Kubernetes Permissions ====="

                        kubectl auth can-i patch deployments                             -n "$K8S_NAMESPACE" --quiet

                        if kubectl auth can-i delete nodes --quiet; then
                            echo "ERROR: Unexpected cluster-level permission"
                            exit 1
                        fi

                        echo "===== Determine Allowed Public CIDR ====="

                        PUBLIC_IP=$(curl -4fsS --max-time 15                             https://checkip.amazonaws.com)

                        test -n "$PUBLIC_IP"
                        PUBLIC_CIDR="$PUBLIC_IP/32"

                        echo "===== Deploy Application Using Helm ====="

                        helm upgrade --install "$HELM_RELEASE" ./helm-chart                             --kube-context devops-eks                             --namespace "$K8S_NAMESPACE"                             -f helm-chart/values-aws.yaml                             --set-string image.repository="$ECR_REPOSITORY"                             --set-string image.tag="$GIT_SHA"                             --set-string "ingress.annotations.alb\\.ingress\\.kubernetes\\.io/inbound-cidrs=$PUBLIC_CIDR"                             --atomic                             --wait                             --timeout 5m

                        echo "===== Verify Rolling Deployment ====="

                        kubectl rollout status deployment/"$APP_NAME"                             -n "$K8S_NAMESPACE"                             --timeout=300s

                        kubectl get pods -n "$K8S_NAMESPACE"                             -l app="$APP_NAME" -o wide

                        echo "===== Verify Deployed Image ====="

                        DEPLOYED_IMAGE=$(kubectl get deployment "$APP_NAME"                             -n "$K8S_NAMESPACE"                             -o jsonpath='{.spec.template.spec.containers[0].image}')

                        test "$DEPLOYED_IMAGE" = "$ECR_REPOSITORY:$GIT_SHA"

                        echo "===== Application Smoke Tests ====="

                        ALB_HOST=$(kubectl get ingress                             "$HELM_RELEASE-devops-production-platform"                             -n "$K8S_NAMESPACE"                             -o jsonpath='{.status.loadBalancer.ingress[0].hostname}')

                        test -n "$ALB_HOST"

                        for ENDPOINT in health db-health; do
                            curl --fail --silent --show-error                                 --connect-timeout 5                                 --max-time 15                                 --retry 12                                 --retry-delay 5                                 --retry-all-errors                                 "http://$ALB_HOST/$ENDPOINT"

                            echo ""
                        done

                        echo "===== EKS Deployment Successful ====="
                    '''
                }
            }
        }
    }
}
