# Task API - Service Level Objectives

| Item | Value |
| --- | --- |
| Service | task-api (namespace `task-api-dev`) |
| Owner | you |
| Users | anyone calling `/api/tasks` |
| Review | every month, or after any incident |

## SLIs (what we measure)

| SLI | Good event | Valid event | Prometheus source |
| --- | --- | --- | --- |
| Availability | response is not 5xx | every request to `/api/tasks*` | `http_server_requests_seconds_count` |
| Latency | response in under 500 ms | every request to `/api/tasks*` | `http_server_requests_seconds_bucket` |

## SLOs (targets)

| SLO | Target | Window | Error budget |
| --- | --- | --- | --- |
| Availability | 99.5 % | 30 days, rolling | 0.5 % of requests, about 3 h 36 min of full outage |
| Latency | p95 < 500 ms | 30 days, rolling | 5 % of requests may be slower |

## Alerts (from `deploy/helm/task-api/templates/prometheusrule.yaml`)

| Alert | Condition | Severity | Meaning |
| --- | --- | --- | --- |
| TaskApiErrorBudgetFastBurn | error ratio > 14.4 x budget over 1 h and 5 m | critical (page) | 2 % of the monthly budget gone in 1 hour |
| TaskApiErrorBudgetSlowBurn | error ratio > 6 x budget over 6 h and 30 m | warning (ticket) | 5 % of the monthly budget gone in 6 hours |
| TaskApiHighLatency | p95 > 500 ms for 10 min | warning | latency objective at risk |
| TaskApiDown | no pod scraped for 2 min | critical | service unreachable |

## Error budget policy

- Budget left > 50 %: ship as usual.
- Budget left 0-50 %: only low-risk changes; every deploy needs a rollback plan.
- Budget spent: feature freeze; reliability work only until the budget recovers; write a postmortem.

## Exercise

Change the availability target to 99.9 % in `values.yaml`. Recompute the error budget in minutes per month and explain why the alerts now fire much sooner.
