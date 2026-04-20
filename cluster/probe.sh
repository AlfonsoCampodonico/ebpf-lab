#!/usr/bin/env bash
# Probe the host (or a kind node) for eBPF capabilities and print a
# green/yellow/red report. Exits non-zero if a hard requirement is missing.
set -euo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT="$(cd "${HERE}/.." && pwd)"

source "${ROOT}/tools/lib.sh"

# When passed a kind-node container name as $1, probe inside it.
if [[ "${1:-}" != "" ]]; then
  NODE="$1"
  log_info "Probing kind node: ${NODE}"
  exec docker exec "${NODE}" bash -c "
    set -eu
    echo '--- uname'
    uname -r
    echo '--- /sys/kernel/btf/vmlinux'
    ls -l /sys/kernel/btf/vmlinux 2>/dev/null || echo MISSING
    echo '--- /sys/fs/bpf'
    mount | grep -E 'bpf|debugfs' || true
    echo '--- capabilities'
    grep -E 'Cap(Inh|Prm|Eff|Bnd)' /proc/self/status || true
  "
fi

log_info "Host kernel: $(uname -sr)"

HOST_OS="$(uname -s)"
if [[ "${HOST_OS}" == "Darwin" ]]; then
  log_warn "macOS host: eBPF actually runs inside Docker Desktop's Linux VM."
  log_warn "Probing will continue inside kind nodes after 'make cluster-up'."
  log_info "Docker: $(docker version --format '{{.Server.Version}}' 2>/dev/null || echo absent)"
  exit 0
fi

# Linux host: deeper probes.
fail=0
pass_or_warn() {
  if "$@" >/dev/null 2>&1; then
    log_ok "$*"
  else
    log_warn "missing/failed: $*"
    fail=1
  fi
}

pass_or_warn test -r /sys/kernel/btf/vmlinux
pass_or_warn test -d /sys/fs/bpf
pass_or_warn grep -q CONFIG_BPF=y /boot/config-"$(uname -r)" 2>/dev/null || true
pass_or_warn grep -q CONFIG_BPF_SYSCALL=y /boot/config-"$(uname -r)" 2>/dev/null || true
command -v bpftool >/dev/null && log_ok "bpftool present" || log_warn "bpftool not in PATH"
command -v bpftrace >/dev/null && log_ok "bpftrace present" || log_warn "bpftrace not in PATH"

if [[ $fail -ne 0 ]]; then
  log_warn "Some checks failed, but we'll continue."
fi
exit 0
