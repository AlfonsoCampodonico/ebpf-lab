#!/usr/bin/env bash
# Lab 01 — Hello eBPF verifier.
#
# Strategy:
#   1. Confirm bpftrace is available on a kind node (install if missing).
#   2. Copy the student's challenge script into the node.
#   3. Deploy the noisy workload to generate execs.
#   4. Run the script for ~5s inside the node.
#   5. Grade the captured output against the spec.
set -euo pipefail

LAB_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT="$(cd "${LAB_DIR}/../.." && pwd)"
source "${ROOT}/tools/lib.sh"

ensure_cluster
need_cmd docker

SCRIPT="${LAB_DIR}/challenge/trace-execs.bt"
if [[ ! -s "${SCRIPT}" ]]; then
  log_err "challenge script missing: ${SCRIPT}"
  exit 1
fi

# Fail fast if the student hasn't edited the file.
if grep -q 'TODO 1' "${SCRIPT}" && ! grep -q 'printf.*args->filename\|printf.*\$path' "${SCRIPT}"; then
  log_err "challenge/trace-execs.bt still contains TODO placeholders."
  log_dim  "Edit it before running verify."
  exit 1
fi

log_info "Deploying noisy workload"
kubectl apply -f "${LAB_DIR}/manifests/noisy.yaml" >/dev/null
kubectl -n ebpf-lab wait --for=condition=Ready pod/noisy --timeout=90s >/dev/null

NODE="$(kubectl get pod -n ebpf-lab noisy -o jsonpath='{.spec.nodeName}')"
log_info "Workload scheduled on node: ${NODE}"

log_info "Ensuring bpftrace is installed on ${NODE} (one-time, ~30s)"
docker exec "${NODE}" bash -lc '
  set -e
  command -v bpftrace >/dev/null && exit 0
  export DEBIAN_FRONTEND=noninteractive
  apt-get update -qq
  apt-get install -y -qq bpftrace
' >/dev/null

log_info "Copying student script into node"
docker cp "${SCRIPT}" "${NODE}:/tmp/trace-execs.bt"

log_info "Running student script for 6 seconds"
OUT="$(mktemp)"
set +e
docker exec "${NODE}" timeout --preserve-status 6 bpftrace /tmp/trace-execs.bt >"${OUT}" 2>&1
rc=$?
set -e

content="$(cat "${OUT}")"
rm -f "${OUT}"

failed=0
assert_contains "${content}" "PID"   "header contains PID column"   || failed=1
assert_contains "${content}" "UID"   "header contains UID column"   || failed=1
assert_contains "${content}" "PPID"  "header contains PPID column"  || failed=1
assert_contains "${content}" "PATH"  "header contains PATH column"  || failed=1
assert_contains "${content}" "@by_path" "map @by_path was printed"  || failed=1

# Must have seen at least one exec. busybox runs ls/date/whoami.
if echo "${content}" | grep -Eq '/(bin|usr/bin)/(ls|date|whoami)'; then
  log_ok "assert: captured at least one expected noisy exec (ls/date/whoami)"
else
  log_err "assert failed: expected to see /bin/ls, /bin/date, or whoami in output"
  failed=1
fi

if [[ "${failed}" -ne 0 ]]; then
  log_err "Lab 01 verification FAILED"
  exit 1
fi

log_ok "Lab 01 PASSED."
