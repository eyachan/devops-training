# Shortcuts for the lab. Run "make help" to list them.
SHELL := /bin/bash
CLUSTER := devops-lab
NS := task-api-dev

.PHONY: help
help: ## List the targets
	@grep -E '^[a-zA-Z_-]+:.*?## ' $(MAKEFILE_LIST) | awk 'BEGIN {FS = ":.*?## "}; {printf "  %-18s %s\n", $$1, $$2}'

## ---------- Phase 1: app ----------
.PHONY: run test
run: ## Run the API locally with in-memory H2 (port 8080)
	cd app && mvn spring-boot:run

test: ## Build and run the tests
	cd app && mvn -B verify

## ---------- Phase 2: Docker ----------
.PHONY: image compose-up compose-down
image: ## Build the Docker image task-api:local
	docker build -t task-api:local app

compose-up: ## Start API + PostgreSQL with Docker Compose
	docker compose up -d --build

compose-down: ## Stop Docker Compose (keeps the database volume)
	docker compose down

## ---------- Phase 4: Jenkins ----------
.PHONY: jenkins-up jenkins-down jenkins-password
jenkins-up: ## Start Jenkins on http://localhost:8081
	DOCKER_GID=$$(getent group docker | cut -d: -f3) docker compose -f jenkins/docker-compose.yml up -d --build

jenkins-down: ## Stop Jenkins
	docker compose -f jenkins/docker-compose.yml down

jenkins-password: ## Print the first-login admin password
	docker exec jenkins cat /var/jenkins_home/secrets/initialAdminPassword

## ---------- Phase 5: Kubernetes ----------
.PHONY: cluster-up cluster-down kind-load k8s-raw k8s-raw-delete
cluster-up: ## Create the kind cluster
	./scripts/cluster-up.sh

cluster-down: ## Delete the kind cluster
	./scripts/cluster-down.sh

kind-load: image ## Build task-api:local and load it into kind
	kind load docker-image task-api:local --name $(CLUSTER)

k8s-raw: ## Deploy the raw manifests (namespace lab-raw)
	kubectl apply -f k8s/manifests/

k8s-raw-delete: ## Remove the raw manifests
	kubectl delete -f k8s/manifests/ --ignore-not-found

## ---------- Phase 6: Helm ----------
.PHONY: helm-lint helm-template helm-local helm-delete
helm-lint: ## Lint the chart
	helm lint deploy/helm/task-api -f deploy/helm/task-api/values-dev.yaml

helm-template: ## Render the chart to stdout
	helm template task-api deploy/helm/task-api -n $(NS) -f deploy/helm/task-api/values-dev.yaml

helm-local: kind-load ## Install the chart with the local image
	helm upgrade --install task-api deploy/helm/task-api -n $(NS) --create-namespace \
	  -f deploy/helm/task-api/values-dev.yaml --set image.repository=task-api --set image.tag=local --wait

helm-delete: ## Uninstall the chart
	helm uninstall task-api -n $(NS)

## ---------- Phase 7: Argo CD ----------
.PHONY: argocd-install argocd-password argocd-ui
argocd-install: ## Install Argo CD in the cluster
	kubectl create namespace argocd --dry-run=client -o yaml | kubectl apply -f -
	kubectl apply -n argocd --server-side --force-conflicts -f https://raw.githubusercontent.com/argoproj/argo-cd/stable/manifests/install.yaml
	kubectl -n argocd rollout status deploy/argocd-server --timeout=300s

argocd-password: ## Print the Argo CD admin password
	kubectl -n argocd get secret argocd-initial-admin-secret -o jsonpath='{.data.password}' | base64 -d; echo

argocd-ui: ## Open Argo CD on https://localhost:8443
	kubectl -n argocd port-forward svc/argocd-server 8443:443

## ---------- Phase 8: Terraform + LocalStack ----------
.PHONY: localstack-up localstack-down tf-init tf-plan tf-apply tf-destroy
localstack-up: ## Start LocalStack (needs LOCALSTACK_AUTH_TOKEN)
	docker compose -f infra/localstack/docker-compose.yml up -d

localstack-down: ## Stop LocalStack
	docker compose -f infra/localstack/docker-compose.yml down

tf-init: ## terraform init
	cd infra/terraform && terraform init

tf-plan: ## terraform plan
	cd infra/terraform && terraform plan

tf-apply: ## terraform apply
	cd infra/terraform && terraform apply

tf-destroy: ## terraform destroy
	cd infra/terraform && terraform destroy

## ---------- Phase 9: monitoring ----------
.PHONY: monitoring-install grafana-ui prometheus-ui
monitoring-install: ## Install kube-prometheus-stack + the Grafana dashboard
	helm repo add prometheus-community https://prometheus-community.github.io/helm-charts
	helm repo update
	helm upgrade --install kube-prometheus-stack prometheus-community/kube-prometheus-stack \
	  -n monitoring --create-namespace -f monitoring/kube-prometheus-stack-values.yaml --wait --timeout 10m
	kubectl apply -f monitoring/grafana-dashboard.yaml

grafana-ui: ## Open Grafana on http://localhost:3000 (admin / devops-lab)
	kubectl -n monitoring port-forward svc/kube-prometheus-stack-grafana 3000:80

prometheus-ui: ## Open Prometheus on http://localhost:9090
	kubectl -n monitoring port-forward svc/kube-prometheus-stack-prometheus 9090:9090

## ---------- Phase 10: SRE ----------
.PHONY: smoke load chaos-on chaos-off
smoke: ## 1-minute k6 smoke test against localhost:8080
	docker run --rm -i --network host -e BASE_URL=http://localhost:8080 grafana/k6 run - < loadtest/smoke.js

load: ## 6-minute k6 load test against localhost:8080
	docker run --rm -i --network host -e BASE_URL=http://localhost:8080 grafana/k6 run - < loadtest/load.js

chaos-on: ## Inject 20 % errors + 300 ms latency on every API pod
	./scripts/chaos.sh on

chaos-off: ## Remove fault injection from every API pod
	./scripts/chaos.sh off
