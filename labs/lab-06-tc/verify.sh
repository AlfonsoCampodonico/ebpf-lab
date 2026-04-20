#!/usr/bin/env bash
set -euo pipefail

LAB_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT="$(cd "${LAB_DIR}/../.." && pwd)"
source "${ROOT}/tools/lib.sh"

need_cmd docker

SRC="${LAB_DIR}/challenge/bpf/tc_dscp.bpf.c"
[[ -s "${SRC}" ]] || { log_err "missing: ${SRC}"; exit 1; }

failed=0
check() {
  if grep -Eq "$2" "$1"; then log_ok "assert: $3"
  else log_err "assert failed: $3"; failed=1
  fi
}

check "$SRC" 'bpf_skb_store_bytes'     "uses bpf_skb_store_bytes"
check "$SRC" 'bpf_l3_csum_replace'     "recomputes L3 checksum"
check "$SRC" '46|DSCP_EF'              "references DSCP 46"
check "$SRC" '& 0x3|& 3|0x03'          "preserves ECN bits"

log_info "Compiling"
if ! docker run --rm -v "${LAB_DIR}:/src" -w /src \
    ghcr.io/cilium/ebpf-builder:latest \
    bash -lc 'clang -O2 -g -target bpf -c challenge/bpf/tc_dscp.bpf.c -o /tmp/out.o' \
    >/tmp/tc_compile.log 2>&1; then
  log_err "compile failed:"
  sed 's/^/    /' /tmp/tc_compile.log
  failed=1
else
  log_ok "compile: clean"
fi

[[ $failed -eq 0 ]] && { log_ok "Lab 06 PASSED."; exit 0; }
log_err "Lab 06 FAILED"; exit 1
