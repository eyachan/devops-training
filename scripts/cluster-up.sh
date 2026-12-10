#!/usr/bin/env bash
# Phase 5: create the kind cluster (safe to re-run)
set -euo pipefail
cd "$(dirname "$0")/.."

CLUSTER=devops-lab

if kind get clusters | grep -qx "$CLUSTER"; then
  echo "Cluster $CLUSTER already exists"
else
  kind create cluster --config k8s/kind-config.yaml
fi

kubectl config use-context "kind-$CLUSTER"
kubectl wait --for=condition=Ready nodes --all --timeout=180s
kubectl get nodes -o wide
