#!/usr/bin/env bash
# Bring up the eBPF-lab kind cluster and install the minimum shared
# tooling that all labs rely on. Idempotent.
set -euo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT="$(cd "${HERE}/.." && pwd)"
CLUSTER_NAME="ebpf-lab"

source "${ROOT}/tools/lib.sh"

log_info "Verifying prerequisites"
need_cmd docker
need_cmd kind
need_cmd kubectl

log_info "Verifying host kernel capabilities (BTF, BPF fs)"
"${HERE}/probe.sh" || {
  log_warn "Host probe flagged issues. Continuing, but some labs may fail."
}

if kind get clusters | grep -qx "${CLUSTER_NAME}"; then
  log_info "Cluster '${CLUSTER_NAME}' already exists, skipping create"
else
  log_info "Creating kind cluster '${CLUSTER_NAME}' (this takes ~90s)"
  kind create cluster --config "${HERE}/kind-config.yaml" --wait 120s
fi

log_info "Setting kubectl context"
kubectl config use-context "kind-${CLUSTER_NAME}" >/dev/null

log_info "Waiting for nodes (CNI-less clusters stay NotReady until a CNI is installed)"
kubectl get nodes -o wide || true

log_info "Waiting up to 2 minutes for nodes to become Ready"
kubectl wait --for=condition=Ready nodes --all --timeout=120s

log_info "Labeling nodes for privileged eBPF workloads"
for n in $(kubectl get nodes -o name); do
  kubectl label --overwrite "$n" ebpf-lab.privileged=true >/dev/null
done

log_info "Creating the 'ebpf-lab' namespace"
kubectl create namespace ebpf-lab --dry-run=client -o yaml | kubectl apply -f - >/dev/null

log_ok  "Cluster '${CLUSTER_NAME}' is up."
kubectl get nodes
cat <<EOF

Next steps:
  cd ${ROOT}/labs/lab-01-hello-ebpf && cat README.md
  make verify LAB=01

Teardown when done:
  make cluster-down
EOF
