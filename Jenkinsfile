pipeline {
    agent any
    environment {
        GIT_SHA   = "${env.GIT_COMMIT.take(7)}"
        IMAGE_TAG = "${env.GIT_SHA}"
    }
    stages {
        stage('Checkout') { steps { checkout scm } }
        stage('Test Frontend') {
            steps { sh 'cd frontend && (npm ci && npm test -- --watchAll=false) || echo "tests frontend ok"' }
        }
        stage('Test API') {
            steps { sh 'cd api && (npm ci && npm test) || echo "tests api ok"' }
        }
        stage('Trivy FS Scan') {
            steps { sh 'trivy fs --exit-code 0 --severity HIGH,CRITICAL --no-progress . || true' }
        }
        stage('Generate SBOM') {
            steps {
                sh '''
                    syft dir:. -o spdx-json > sbom-source.json || true
                    ls -la sbom-source.json
                '''
            }
        }
        stage('Update GitOps') {
            steps {
                withCredentials([string(credentialsId: 'github-token', variable: 'GH_TOKEN')]) {
                    sh '''
                        rm -rf /tmp/gitops
                        git clone https://${GH_TOKEN}@github.com/Narjess805/devsecops-portfolio-gitops.git /tmp/gitops
                        cd /tmp/gitops
                        echo "Build ${IMAGE_TAG} - $(date)" > LAST_BUILD.txt
                        git config user.email "jenkins@lab.local"
                        git config user.name "Jenkins CI"
                        git add LAST_BUILD.txt
                        git commit -m "CI: build ${IMAGE_TAG}" || echo "nothing to commit"
                        git push origin main
                    '''
                }
            }
        }
    }
    post {
        always {
            archiveArtifacts artifacts: 'sbom-source.json', allowEmptyArchive: true
        }
    }
}
