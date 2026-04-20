#!/usr/bin/env bash
# Lab 07 — verify the student's CiliumNetworkPolicy actually enforces
# the expected allow/deny matrix.
set -euo pipefail

LAB_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT="$(cd "${LAB_DIR}/../.." && pwd)"
source "${ROOT}/tools/lib.sh"

ensure_cluster

POLICY="${LAB_DIR}/challenge/policy.yaml"
[[ -s "${POLICY}" ]] || { log_err "missing: ${POLICY}"; exit 1; }

# Require Cilium present.
if ! kubectl -n kube-system get ds cilium >/dev/null 2>&1; then
  log_err "Cilium DaemonSet not found. See README Step 2."
  exit 1
fi

if ! kubectl get crd ciliumnetworkpolicies.cilium.io >/dev/null 2>&1; then
  log_err "Cilium CRDs not installed."
  exit 1
fi

log_info "Applying student policy"
kubectl apply -f "${POLICY}" >/dev/null

log_info "Waiting 5s for policy to propagate"
sleep 5

ok=0; fail=0
expect_ok() {
  if kubectl -n ebpf-lab exec frontend -- sh -c "$1" >/dev/null 2>&1; then
    log_ok "expected allow: $2"; ok=$((ok+1))
  else
    log_err "expected allow but got DENY: $2"; fail=$((fail+1))
  fi
}
expect_deny() {
  # Use timeout to avoid hanging forever on a TCP SYN with no RST.
  if ! kubectl -n ebpf-lab exec frontend -- sh -c "timeout 3 $1" >/dev/null 2>&1; then
    log_ok "expected deny: $2"; ok=$((ok+1))
  else
    log_err "expected deny but got ALLOW: $2"; fail=$((fail+1))
  fi
}

expect_ok    "curl -sS --max-time 3 api:8080"       "frontend -> api:8080"
expect_deny  "curl -sS --max-time 3 db:5432"        "frontend -> db:5432"
expect_ok    "nslookup kubernetes.default"           "DNS egress"

# api -> db must work; check from api pod
if kubectl -n ebpf-lab exec api -- sh -c 'wget -q --timeout=3 -O /dev/null db:5432' 2>/dev/null; then
  log_ok "expected allow: api -> db:5432"; ok=$((ok+1))
else
  log_err "api -> db denied (should be allowed)"; fail=$((fail+1))
fi

# db should NOT be able to reach api
if ! kubectl -n ebpf-lab exec db -- sh -c 'timeout 3 wget -q -O /dev/null api:8080' 2>/dev/null; then
  log_ok "expected deny: db -> api"; ok=$((ok+1))
else
  log_err "db -> api allowed (should be denied)"; fail=$((fail+1))
fi

log_info "Passed ${ok}, failed ${fail}"
[[ $fail -eq 0 ]] && { log_ok "Lab 07 PASSED."; exit 0; }
log_err "Lab 07 FAILED"; exit 1
