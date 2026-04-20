#!/usr/bin/env bash
# Dump the per-CPU counters for the attached XDP program.
set -euo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT="$(cd "${HERE}/../../.." && pwd)"
source "${ROOT}/tools/lib.sh"

NODE="$(pick_node)"
docker exec "${NODE}" bash -lc '
  apt-get install -y -qq bpftool >/dev/null 2>&1 || true
  MAP_ID=$(bpftool map list | awk "/counters/ {print \$1}" | tr -d :)
  [[ -n "$MAP_ID" ]] || { echo "no counters map; is the program attached?"; exit 1; }
  echo "--- counters ---"
  bpftool map dump id "$MAP_ID"
'
