# devops-lab

A hands-on DevOps / SRE practice project: a small Spring Boot API taken from `git push` to a monitored Kubernetes deployment, using only free tools on a laptop (Windows + WSL2).

## What is inside

| Folder | Phase | What it shows |
| --- | --- | --- |
| `app/` | 1-2 | Spring Boot 4.2 Task API (Java 21), multi-stage non-root Dockerfile, chaos endpoint |
| `docker-compose.yml` | 2 | API + PostgreSQL locally |
| `.github/workflows/` | 3, 8 | CI: test, build, Trivy scan, push to GHCR, GitOps tag bump; Terraform checks |
| `Jenkinsfile`, `jenkins/` | 4 | Same pipeline on a self-hosted Jenkins |
| `k8s/` | 5 | kind cluster + raw Kubernetes manifests |
| `deploy/helm/task-api/` | 6, 9, 10 | Helm chart with probes, security context, ServiceMonitor, SLO burn-rate alerts |
| `deploy/argocd/` | 7 | Argo CD Application (GitOps) |
| `infra/` | 8 | Terraform for S3, DynamoDB, SQS, IAM on LocalStack |
| `monitoring/` | 9 | kube-prometheus-stack values + Grafana dashboard |
| `loadtest/`, `docs/` | 10 | k6 tests, SLOs, runbook, postmortem template |

## Quick start

```bash
make help            # list every shortcut
make test            # build + unit tests
make compose-up      # API + PostgreSQL on http://localhost:8080
curl -s -X POST localhost:8080/api/tasks -H 'Content-Type: application/json' -d '{"title":"hello"}'
curl -s localhost:8080/api/tasks | jq
make compose-down
```

## API

| Method | Path | Notes |
| --- | --- | --- |
| GET | `/api/tasks` | newest 50 tasks |
| GET | `/api/tasks/{id}` | 404 if missing |
| POST | `/api/tasks` | `{"title":"..."}` -> 201 |
| PUT | `/api/tasks/{id}` | `{"title":"...","done":true}` |
| DELETE | `/api/tasks/{id}` | 204 |
| GET/POST/DELETE | `/api/chaos` | lab only: `{"errorRate":0.2,"latencyMs":300}` |
| GET | `/actuator/health/liveness`, `/actuator/health/readiness` | Kubernetes probes |
| GET | `/actuator/prometheus` | metrics |

## Before your first push

Replace `CHANGE_ME` with your GitHub username in `deploy/argocd/application.yaml`, `deploy/helm/task-api/values.yaml` and `values-dev.yaml`:

```bash
grep -rl CHANGE_ME . | xargs sed -i 's/CHANGE_ME/your-github-username/g'
```

Lab-only shortcuts you should be able to explain in an interview: plain passwords in `values.yaml`, `ddl-auto: update` instead of migrations, the chaos endpoint, actions pinned by tag instead of commit SHA.
