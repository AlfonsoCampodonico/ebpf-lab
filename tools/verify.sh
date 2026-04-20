#!/usr/bin/env bash
# Dispatcher: `tools/verify.sh 03` runs labs/lab-03-*/verify.sh
set -euo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT="$(cd "${HERE}/.." && pwd)"
source "${HERE}/lib.sh"

if [[ $# -lt 1 ]]; then
  log_err "usage: $0 <lab-number>   (e.g. $0 01)"
  exit 2
fi

num="$1"
num="${num#lab-}"             # allow "lab-03"
num="$(printf '%02d' "$((10#${num}))")"  # normalize "3" → "03"

match=("${ROOT}/labs/lab-${num}-"*)
if [[ ! -d "${match[0]}" ]]; then
  log_err "no lab directory matches lab-${num}-*"
  exit 2
fi

lab_dir="${match[0]}"
verify="${lab_dir}/verify.sh"
if [[ ! -x "${verify}" ]]; then
  log_err "no executable verify.sh in ${lab_dir}"
  exit 2
fi

log_info "Running verifier for $(basename "${lab_dir}")"
exec "${verify}"
