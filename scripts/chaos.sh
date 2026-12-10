#!/usr/bin/env bash
# Phase 10: turn fault injection on or off on EVERY task-api pod.
# Each pod keeps its own chaos settings, so calling the Service would only reach one of them.
#   ./scripts/chaos.sh on [errorRate] [latencyMs]     e.g. ./scripts/chaos.sh on 0.2 300
#   ./scripts/chaos.sh off
set -euo pipefail

NS="${NS:-task-api-dev}"
MODE="${1:-}"
ERROR_RATE="${2:-0.2}"
LATENCY_MS="${3:-300}"
LOCAL_PORT=18080

if [[ "$MODE" != "on" && "$MODE" != "off" ]]; then
  echo "usage: $0 on [errorRate] [latencyMs] | off" >&2
  exit 1
fi

pods=$(kubectl -n "$NS" get pods -l app.kubernetes.io/component=api -o name)
[[ -z "$pods" ]] && { echo "No task-api pods in namespace $NS" >&2; exit 1; }

for pod in $pods; do
  kubectl -n "$NS" port-forward "$pod" "${LOCAL_PORT}:8080" >/dev/null 2>&1 &
  pf=$!
  sleep 2
  if [[ "$MODE" == "on" ]]; then
    curl -fsS -X POST "localhost:${LOCAL_PORT}/api/chaos" -H 'Content-Type: application/json' \
      -d "{\"errorRate\":${ERROR_RATE},\"latencyMs\":${LATENCY_MS}}"
    echo "  <- $pod"
  else
    curl -fsS -X DELETE "localhost:${LOCAL_PORT}/api/chaos" && echo "chaos off <- $pod"
  fi
  kill "$pf" 2>/dev/null || true
  wait "$pf" 2>/dev/null || true
done
