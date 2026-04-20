#!/usr/bin/env bash
# Lab 04 grades structurally: it checks that the student's BPF C and Go
# code contain the required primitives and compiles cleanly inside the
# builder container. It does *not* run the DaemonSet — students do that
# manually with `make run`.
set -euo pipefail

LAB_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT="$(cd "${LAB_DIR}/../.." && pwd)"
source "${ROOT}/tools/lib.sh"

need_cmd docker

BPF_C="${LAB_DIR}/challenge/bpf/execlog.bpf.c"
MAIN_GO="${LAB_DIR}/challenge/main.go"

failed=0

check_regex() {
  local file="$1" regex="$2" msg="$3"
  if grep -Eq "$regex" "$file"; then
    log_ok  "assert: $msg"
  else
    log_err "assert failed: $msg  (pattern: $regex)"
    failed=1
  fi
}

log_info "Structural grading of BPF program"
check_regex "$BPF_C" 'BPF_MAP_TYPE_PERCPU_HASH'   "declares PERCPU_HASH counts map"
check_regex "$BPF_C" 'BPF_MAP_TYPE_RINGBUF'       "declares RINGBUF events map"
check_regex "$BPF_C" 'bpf_ringbuf_reserve'        "uses bpf_ringbuf_reserve"
check_regex "$BPF_C" 'bpf_ringbuf_submit'         "uses bpf_ringbuf_submit"
check_regex "$BPF_C" 'bpf_probe_read_user_str'    "uses bpf_probe_read_user_str for filename"
check_regex "$BPF_C" 'sync_fetch_and_add|bpf_map_update_elem' "increments counts map"

log_info "Structural grading of Go loader"
check_regex "$MAIN_GO" 'loadBpfObjects'           "loads generated objects"
check_regex "$MAIN_GO" 'link\.Tracepoint'         "attaches via link.Tracepoint"
check_regex "$MAIN_GO" 'ringbuf\.NewReader'       "opens ringbuf reader"
check_regex "$MAIN_GO" '\.Iterate\(\)'            "iterates counts map for top-5"

log_info "Attempting build inside builder container"
if docker run --rm -v "${LAB_DIR}/challenge:/src" -w /src \
    ghcr.io/cilium/ebpf-builder:latest \
    bash -lc 'go mod tidy && go generate ./... && go vet ./...' \
    >/dev/null 2>&1; then
  log_ok "build: generate + vet succeeded"
else
  log_err "build failed — run 'cd challenge && make build' to see errors"
  failed=1
fi

[[ $failed -eq 0 ]] && { log_ok "Lab 04 PASSED."; exit 0; }
log_err "Lab 04 FAILED"; exit 1
