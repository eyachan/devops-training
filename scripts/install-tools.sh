#!/usr/bin/env bash
# Phase 0: installs every lab tool inside Ubuntu (WSL2) on an x86_64 laptop.
# Run it as your normal user (it calls sudo when needed):  bash scripts/install-tools.sh
# Safe to re-run: tools that are already installed are skipped.
set -euo pipefail

KIND_VERSION="${KIND_VERSION:-v0.31.0}"   # check https://github.com/kubernetes-sigs/kind/releases
HELM_VERSION="${HELM_VERSION:-v4.2.3}"    # check https://github.com/helm/helm/releases

if [[ "$(uname -m)" != "x86_64" ]]; then
  echo "This script downloads amd64 binaries. On ARM, replace amd64 with arm64 in the URLs." >&2
  exit 1
fi

have() { command -v "$1" >/dev/null 2>&1; }
step() { echo; echo "==> $*"; }

TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
cd "$TMP"

step "Base packages: git, Java 21, Maven, make, unzip, jq"
sudo apt-get update -y
sudo apt-get install -y ca-certificates curl gnupg lsb-release git openjdk-21-jdk maven make unzip jq

if ! have docker; then
  step "Docker Engine (official apt repo)"
  sudo install -m 0755 -d /etc/apt/keyrings
  sudo curl -fsSL https://download.docker.com/linux/ubuntu/gpg -o /etc/apt/keyrings/docker.asc
  sudo chmod a+r /etc/apt/keyrings/docker.asc
  codename="$(. /etc/os-release && echo "$VERSION_CODENAME")"
  echo "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.asc] https://download.docker.com/linux/ubuntu ${codename} stable" \
    | sudo tee /etc/apt/sources.list.d/docker.list >/dev/null
  sudo apt-get update -y
  sudo apt-get install -y docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin
  sudo usermod -aG docker "$USER"
  echo "Docker installed. Close and reopen Ubuntu so 'docker' works without sudo."
fi

if ! have kubectl; then
  step "kubectl (latest stable)"
  ver="$(curl -fsSL https://dl.k8s.io/release/stable.txt)"
  curl -fsSLo kubectl "https://dl.k8s.io/release/${ver}/bin/linux/amd64/kubectl"
  sudo install -m 0755 kubectl /usr/local/bin/kubectl
fi

if ! have kind; then
  step "kind ${KIND_VERSION}"
  curl -fsSLo kind "https://kind.sigs.k8s.io/dl/${KIND_VERSION}/kind-linux-amd64"
  sudo install -m 0755 kind /usr/local/bin/kind
fi

if ! have helm; then
  step "Helm ${HELM_VERSION}"
  curl -fsSL "https://get.helm.sh/helm-${HELM_VERSION}-linux-amd64.tar.gz" | tar xz
  sudo install -m 0755 linux-amd64/helm /usr/local/bin/helm
fi

if ! have k9s; then
  step "k9s (latest)"
  curl -fsSL https://github.com/derailed/k9s/releases/latest/download/k9s_Linux_amd64.tar.gz | tar xz k9s
  sudo install -m 0755 k9s /usr/local/bin/k9s
fi

if ! have argocd; then
  step "Argo CD CLI (latest)"
  curl -fsSLo argocd https://github.com/argoproj/argo-cd/releases/latest/download/argocd-linux-amd64
  sudo install -m 0755 argocd /usr/local/bin/argocd
fi

if ! have terraform; then
  step "Terraform (HashiCorp apt repo)"
  curl -fsSL https://apt.releases.hashicorp.com/gpg | sudo gpg --dearmor --yes -o /usr/share/keyrings/hashicorp-archive-keyring.gpg
  echo "deb [signed-by=/usr/share/keyrings/hashicorp-archive-keyring.gpg] https://apt.releases.hashicorp.com $(lsb_release -cs) main" \
    | sudo tee /etc/apt/sources.list.d/hashicorp.list >/dev/null
  sudo apt-get update -y
  sudo apt-get install -y terraform
fi

if ! have aws; then
  step "AWS CLI v2"
  curl -fsSLo awscliv2.zip https://awscli.amazonaws.com/awscli-exe-linux-x86_64.zip
  unzip -q awscliv2.zip
  sudo ./aws/install
fi

step "Versions"
for cmd in "docker --version" "git --version" "java -version" "mvn -v" "kubectl version --client" \
           "kind version" "helm version --short" "k9s version --short" "argocd version --client --short" \
           "terraform version" "aws --version"; do
  echo "--- $cmd"; $cmd 2>&1 | head -n 2 || true
done

echo
echo "Done. If Docker was just installed: close Ubuntu, reopen it, then run: docker run --rm hello-world"
