#!/usr/bin/env bash
# Capstone verifier — students should replace this with their own.
# The default version just asserts that a project exists.
set -euo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT="$(cd "${HERE}/../.." && pwd)"
source "${ROOT}/tools/lib.sh"

if [[ -x "${HERE}/verify-student.sh" ]]; then
  exec "${HERE}/verify-student.sh"
fi

if [[ ! -f "${HERE}/DESIGN.md" ]] && [[ ! -f "${HERE}/template/DESIGN.md" ]]; then
  log_err "No DESIGN.md — capstone not started."
  exit 1
fi

log_warn "Capstone uses the default stub verifier. Replace with your own"
log_warn "as verify-student.sh when your project is runnable."
log_ok  "Lab 09 (stub) PASSED."
