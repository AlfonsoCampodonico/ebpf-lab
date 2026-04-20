#!/usr/bin/env bash
# Lab 05 verifier — compile the student program, load it, check verifier
# passes.
set -euo pipefail

LAB_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT="$(cd "${LAB_DIR}/../.." && pwd)"
source "${ROOT}/tools/lib.sh"

need_cmd docker
ensure_cluster

SRC="${LAB_DIR}/challenge/bpf/xdp_drop.bpf.c"
[[ -s "${SRC}" ]] || { log_err "missing: ${SRC}"; exit 1; }

failed=0

check_regex() {
  local f="$1" re="$2" msg="$3"
  grep -Eq "$re" "$f" && log_ok "assert: $msg" || { log_err "assert failed: $msg"; failed=1; }
}

check_regex "$SRC" 'XDP_DROP'                  "returns XDP_DROP"
check_regex "$SRC" 'bpf_(htons|ntohs)'         "performs byte-order conversion"
check_regex "$SRC" '(void \*)\(eth \+ 1\) > data_end|ethhdr.*data_end' "bound-checks ethhdr"
check_regex "$SRC" 'ip->ihl'                   "uses ip->ihl for header length"
check_regex "$SRC" 'IPPROTO_UDP'               "filters on UDP"
check_regex "$SRC" '4242'                      "targets port 4242"

log_info "Compiling student program"
if ! docker run --rm -v "${LAB_DIR}:/src" -w /src \
    ghcr.io/cilium/ebpf-builder:latest \
    bash -lc 'clang -O2 -g -target bpf -c challenge/bpf/xdp_drop.bpf.c -o /tmp/out.o' \
    >/tmp/xdp_compile.log 2>&1; then
  log_err "compile failed:"
  sed 's/^/    /' /tmp/xdp_compile.log
  failed=1
else
  log_ok "compile: clean"
fi

log_info "Attempting to attach on kind node (generic XDP)"
if bash "${LAB_DIR}/challenge/attach.sh" >/tmp/xdp_attach.log 2>&1; then
  log_ok "attach: verifier accepted program"
else
  log_err "attach failed — verifier likely rejected the program:"
  sed 's/^/    /' /tmp/xdp_attach.log
  failed=1
fi

# Cleanup: detach
NODE="$(pick_node)"
docker exec "${NODE}" bash -lc 'ip link set dev eth0 xdpgeneric off 2>/dev/null || true' >/dev/null

[[ $failed -eq 0 ]] && { log_ok "Lab 05 PASSED."; exit 0; }
log_err "Lab 05 FAILED"; exit 1
