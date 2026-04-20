#!/usr/bin/env bash
set -euo pipefail

LAB_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT="$(cd "${LAB_DIR}/../.." && pwd)"
source "${ROOT}/tools/lib.sh"

ensure_cluster
need_cmd docker

SCRIPT="${LAB_DIR}/challenge/vfs-read-latency.bt"
[[ -s "${SCRIPT}" ]] || { log_err "missing: ${SCRIPT}"; exit 1; }
grep -Eq 'kprobe:vfs_read|kretprobe:vfs_read' "${SCRIPT}" \
  || { log_err "script must probe vfs_read"; exit 1; }
grep -Eq 'hist\s*\(' "${SCRIPT}" \
  || { log_err "script must use hist()"; exit 1; }

log_info "Deploying io-pressure workload"
kubectl apply -f "${LAB_DIR}/manifests/io-pressure.yaml" >/dev/null
kubectl -n ebpf-lab wait --for=condition=Ready pod/io-pressure --timeout=90s >/dev/null

NODE="$(kubectl get pod -n ebpf-lab io-pressure -o jsonpath='{.spec.nodeName}')"
log_info "Workload on node: ${NODE}"

log_info "Ensuring bpftrace on ${NODE}"
docker exec "${NODE}" bash -lc '
  command -v bpftrace >/dev/null && exit 0
  export DEBIAN_FRONTEND=noninteractive
  apt-get update -qq && apt-get install -y -qq bpftrace
' >/dev/null

docker cp "${SCRIPT}" "${NODE}:/tmp/vfs-read-latency.bt"

log_info "Running script for 8 seconds"
OUT="$(mktemp)"
docker exec "${NODE}" timeout --preserve-status 8 bpftrace /tmp/vfs-read-latency.bt >"${OUT}" 2>&1 || true
content="$(cat "${OUT}")"; rm -f "${OUT}"

failed=0
# A histogram output always includes at least one "[...]" bucket label with @us:
if echo "${content}" | grep -Eq '@us|@\s*:'; then
  log_ok "assert: histogram @us or @ printed"
else
  log_err "assert failed: no histogram found in output"
  failed=1
fi

if echo "${content}" | grep -Eq '\[[0-9,]+\].*@' || echo "${content}" | grep -Eq '\|@+'; then
  log_ok "assert: histogram has buckets"
else
  log_warn "histogram may be empty; continuing"
fi

[[ $failed -eq 0 ]] && { log_ok "Lab 02 PASSED."; exit 0; }
log_err "Lab 02 FAILED"; exit 1
