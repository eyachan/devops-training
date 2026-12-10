# Runbook - Task API

Use this page when an alert fires. Work top to bottom and write what you did in the incident channel (or in a text file for the lab).

## 0. First 5 minutes

1. Acknowledge the alert and note the start time.
2. Open Grafana > dashboard **Task API - RED metrics and SLO**.
3. Answer: is it errors, latency, or no pods at all?

## 1. TaskApiErrorBudgetFastBurn / SlowBurn (too many 5xx)

```bash
NS=task-api-dev
kubectl -n $NS get pods -o wide
kubectl -n $NS logs deploy/task-api --since=15m | grep -iE "error|exception" | tail -50
kubectl -n $NS get events --sort-by=.lastTimestamp | tail -20
curl -s localhost:8080/api/chaos          # lab only: is chaos mode on?
```

Likely causes and fixes:

| Cause | How to see it | Fix |
| --- | --- | --- |
| Chaos mode left on (lab) | `GET /api/chaos` shows errorRate > 0 | `curl -X DELETE localhost:8080/api/chaos` on each pod, or restart the Deployment |
| Bad deploy | errors started right after a new image tag | Roll back: revert the commit in Git (Argo CD syncs it), or `kubectl -n $NS rollout undo deploy/task-api` if Argo CD is not used |
| Database down | logs show connection errors | `kubectl -n $NS get pod task-api-db-0`, check its logs and PVC |

## 2. TaskApiHighLatency (p95 > 500 ms)

```bash
kubectl -n $NS top pods                    # needs metrics-server
kubectl -n $NS describe pod -l app.kubernetes.io/component=api | grep -A5 -i "limits\|throttl"
```

- CPU starved: raise `resources.requests.cpu` or scale out: `kubectl -n $NS scale deploy/task-api --replicas=4` (then make it permanent in Git).
- Latency injected (lab): check `GET /api/chaos` for latencyMs.
- Database slow: check the db pod's CPU and memory.

## 3. TaskApiDown (nothing scraped)

```bash
kubectl -n $NS get deploy,pods,svc,endpoints
kubectl -n $NS describe pod -l app.kubernetes.io/component=api | tail -30
```

- `ImagePullBackOff`: the image tag does not exist or the GHCR package is private.
- `CrashLoopBackOff`: read `kubectl logs --previous`.
- Pods Running but not Ready: readiness probe failing, often the database.

## 4. Close the incident

- Confirm the error ratio is back under the budget line for 15 minutes.
- Write the postmortem with `docs/postmortem-template.md` within 48 hours.
