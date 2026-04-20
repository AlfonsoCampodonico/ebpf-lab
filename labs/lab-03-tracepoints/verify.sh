#!/usr/bin/env bash
set -euo pipefail

LAB_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT="$(cd "${LAB_DIR}/../.." && pwd)"
source "${ROOT}/tools/lib.sh"

ensure_cluster
need_cmd docker

SCRIPT="${LAB_DIR}/challenge/file-audit.bt"
[[ -s "${SCRIPT}" ]] || { log_err "missing: ${SCRIPT}"; exit 1; }
grep -q 'tracepoint:syscalls:sys_enter_openat' "${SCRIPT}" \
  || { log_err "script must attach to sys_enter_openat"; exit 1; }
grep -q 'strncmp' "${SCRIPT}" \
  || { log_err "script must filter at least one path prefix"; exit 1; }

log_info "Deploying file-gen workload"
kubectl apply -f "${LAB_DIR}/manifests/file-gen.yaml" >/dev/null
kubectl -n ebpf-lab wait --for=condition=Ready pod/file-gen --timeout=90s >/dev/null
NODE="$(kubectl get pod -n ebpf-lab file-gen -o jsonpath='{.spec.nodeName}')"

docker exec "${NODE}" bash -lc '
  command -v bpftrace >/dev/null && exit 0
  export DEBIAN_FRONTEND=noninteractive
  apt-get update -qq && apt-get install -y -qq bpftrace
' >/dev/null

docker cp "${SCRIPT}" "${NODE}:/tmp/file-audit.bt"

OUT="$(mktemp)"
docker exec "${NODE}" timeout --preserve-status 6 bpftrace /tmp/file-audit.bt >"${OUT}" 2>&1 || true
content="$(cat "${OUT}")"; rm -f "${OUT}"

failed=0
assert_contains "${content}" "PID"  "header present"       || failed=1
assert_contains "${content}" "PATH" "path column present"  || failed=1
# confirm that /proc / /sys filtering worked: no lines of output should
# contain such paths (there may be header mentions, which we allow):
if echo "${content}" | grep -Eq '^\s*[0-9]+.*\s+/proc/'; then
  log_err "script did not filter /proc/ paths"
  failed=1
else
  log_ok "assert: /proc/ filtered"
fi

[[ $failed -eq 0 ]] && { log_ok "Lab 03 PASSED."; exit 0; }
log_err "Lab 03 FAILED"; exit 1
