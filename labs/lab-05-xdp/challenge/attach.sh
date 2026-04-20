#!/usr/bin/env bash
# Compile the student's XDP program and attach it inside a kind worker
# node. Uses the cilium/ebpf-builder image for clang; attaches with
# `ip link set dev ... xdpgeneric`.
set -euo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
LAB_DIR="$(cd "${HERE}/.." && pwd)"
ROOT="$(cd "${LAB_DIR}/../.." && pwd)"
source "${ROOT}/tools/lib.sh"

ensure_cluster
need_cmd docker

NODE="$(pick_node)"
[[ -n "${NODE}" ]] || { log_err "no ebpf-lab-worker node"; exit 1; }

log_info "Compiling XDP program (bpf->ELF)"
docker run --rm -v "${LAB_DIR}:/src" -w /src \
  ghcr.io/cilium/ebpf-builder:latest \
  bash -lc 'clang -O2 -g -target bpf -D__TARGET_ARCH_$(uname -m) \
            -I/src/challenge/bpf -c /src/challenge/bpf/xdp_drop.bpf.c \
            -o /src/challenge/bpf/xdp_drop.bpf.o'

log_info "Copying program into ${NODE}"
docker cp "${LAB_DIR}/challenge/bpf/xdp_drop.bpf.o" "${NODE}:/tmp/xdp.o"

log_info "Attaching with ip link (generic XDP)"
docker exec "${NODE}" bash -lc '
  apt-get update -qq >/dev/null
  apt-get install -y -qq iproute2 >/dev/null
  IFACE=eth0
  ip link set dev $IFACE xdpgeneric off 2>/dev/null || true
  ip link set dev $IFACE xdpgeneric obj /tmp/xdp.o sec xdp
  echo attached on $IFACE
'
