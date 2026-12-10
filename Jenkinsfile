// Phase 4: the same pipeline as GitHub Actions, on a Jenkins you run yourself
pipeline {
    agent any

    options {
        timestamps()
        disableConcurrentBuilds()
        buildDiscarder(logRotator(numToKeepStr: '10'))
        timeout(time: 30, unit: 'MINUTES')
    }

    environment {
        IMAGE         = 'task-api'
        TAG           = "jenkins-${env.BUILD_NUMBER}"
        TRIVY_VERSION = '0.69.3'   // 0.69.4 to 0.69.6 were malicious: always pin a checked version
        KIND_CLUSTER  = 'devops-lab'
    }

    stages {
        stage('Test') {
            steps {
                dir('app') {
                    sh 'mvn -B verify'
                }
            }
            post {
                always {
                    junit allowEmptyResults: true, testResults: 'app/target/surefire-reports/*.xml'
                }
            }
        }

        stage('Build image') {
            steps {
                sh 'docker build -t ${IMAGE}:${TAG} app'
            }
        }

        stage('Scan image') {
            steps {
                sh '''
                    docker run --rm \
                      -v /var/run/docker.sock:/var/run/docker.sock \
                      -v trivy-cache:/root/.cache \
                      aquasec/trivy:${TRIVY_VERSION} image \
                      --exit-code 1 --severity CRITICAL --ignore-unfixed --no-progress \
                      ${IMAGE}:${TAG}
                '''
            }
        }

        stage('Load into kind') {
            // Only runs when the kind cluster from Phase 5 exists
            when {
                expression {
                    sh(script: 'docker ps -q --filter label=io.x-k8s.kind.cluster=${KIND_CLUSTER} | grep -q .', returnStatus: true) == 0
                }
            }
            steps {
                // Same thing "kind load docker-image" does: import the image into every node
                sh '''
                    for node in $(docker ps --format '{{.Names}}' --filter label=io.x-k8s.kind.cluster=${KIND_CLUSTER}); do
                      echo "Loading ${IMAGE}:${TAG} into ${node}"
                      docker save ${IMAGE}:${TAG} | docker exec -i ${node} ctr --namespace=k8s.io images import --digests -
                    done
                '''
            }
        }
    }

    post {
        success {
            echo "Built ${IMAGE}:${TAG}. Deploy it with: helm upgrade --install task-api deploy/helm/task-api -n task-api-dev --set image.repository=${IMAGE} --set image.tag=${TAG}"
        }
        always {
            cleanWs()
        }
    }
}
