#!/usr/bin/env bash
set -euo pipefail

LAB_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT="$(cd "${LAB_DIR}/../.." && pwd)"
source "${ROOT}/tools/lib.sh"

ensure_cluster

POLICY="${LAB_DIR}/challenge/no-shell.yaml"
[[ -s "${POLICY}" ]] || { log_err "missing: ${POLICY}"; exit 1; }

if ! kubectl -n kube-system get ds tetragon >/dev/null 2>&1; then
  log_err "Tetragon DaemonSet not found. See README Step 1."
  exit 1
fi

if ! kubectl get ns production >/dev/null 2>&1; then
  kubectl apply -f "${LAB_DIR}/manifests/ns-and-pod.yaml" >/dev/null
fi
kubectl -n production wait --for=condition=Ready pod/webserver --timeout=90s >/dev/null

log_info "Applying student policy"
kubectl apply -f "${POLICY}" >/dev/null
sleep 5

log_info "Attempting /bin/sh in production/webserver (should fail)"
set +e
out="$(kubectl -n production exec webserver -- /bin/sh -c 'echo still alive' 2>&1)"
rc=$?
set -e

if [[ $rc -ne 0 ]] || ! echo "$out" | grep -q 'still alive'; then
  log_ok "assert: /bin/sh was killed (rc=$rc)"
  log_dim "  stderr: $out"
else
  log_err "assert failed: /bin/sh succeeded — policy did not enforce"
  exit 1
fi

# Opposite-direction sanity: a shell in default namespace should still work.
if kubectl run -n default --rm -it --restart=Never smoke \
     --image=busybox:1.36 --command -- /bin/sh -c 'echo alive' 2>/dev/null | grep -q alive; then
  log_ok "assert: shells still work in default namespace"
else
  log_warn "could not verify shells still work in default namespace; manually check"
fi

log_ok "Lab 08 PASSED."
