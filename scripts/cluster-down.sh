#!/usr/bin/env bash
# Deletes the kind cluster and everything in it (Argo CD, monitoring, apps)
set -euo pipefail
kind delete cluster --name devops-lab
