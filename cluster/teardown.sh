#!/usr/bin/env bash
set -euo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT="$(cd "${HERE}/.." && pwd)"
CLUSTER_NAME="ebpf-lab"

source "${ROOT}/tools/lib.sh"

need_cmd kind

if kind get clusters | grep -qx "${CLUSTER_NAME}"; then
  log_info "Deleting kind cluster '${CLUSTER_NAME}'"
  kind delete cluster --name "${CLUSTER_NAME}"
  log_ok "Cluster deleted."
else
  log_info "No cluster named '${CLUSTER_NAME}'; nothing to do."
fi
