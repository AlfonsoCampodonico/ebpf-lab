# Shared shell helpers for lab scripts. `source` this.
# shellcheck shell=bash

# ANSI colors if stdout is a tty
if [[ -t 1 ]]; then
  _C_RED=$'\033[31m'
  _C_GRN=$'\033[32m'
  _C_YLW=$'\033[33m'
  _C_BLU=$'\033[34m'
  _C_DIM=$'\033[2m'
  _C_END=$'\033[0m'
else
  _C_RED='' _C_GRN='' _C_YLW='' _C_BLU='' _C_DIM='' _C_END=''
fi

log_info() { printf '%s[*]%s %s\n' "${_C_BLU}" "${_C_END}" "$*"; }
log_ok()   { printf '%s[+]%s %s\n' "${_C_GRN}" "${_C_END}" "$*"; }
log_warn() { printf '%s[!]%s %s\n' "${_C_YLW}" "${_C_END}" "$*" >&2; }
log_err()  { printf '%s[x]%s %s\n' "${_C_RED}" "${_C_END}" "$*" >&2; }
log_dim()  { printf '%s%s%s\n' "${_C_DIM}" "$*" "${_C_END}"; }

need_cmd() {
  command -v "$1" >/dev/null 2>&1 || {
    log_err "required command not found: $1"
    exit 127
  }
}

# assert_contains HAYSTACK NEEDLE [message]
assert_contains() {
  local hay="$1" needle="$2" msg="${3:-expected output to contain: $2}"
  if [[ "$hay" == *"$needle"* ]]; then
    log_ok "assert: $msg"
    return 0
  fi
  log_err "assert failed: $msg"
  log_dim "--- actual output ---"
  printf '%s\n' "$hay" | sed 's/^/  /'
  log_dim "---------------------"
  return 1
}

# run_on_node NODE CMD...
# Executes the command inside a kind node container.
run_on_node() {
  local node="$1"; shift
  docker exec "${node}" bash -lc "$*"
}

# pick_node — prints the first kind worker node name
pick_node() {
  docker ps --format '{{.Names}}' | awk '/ebpf-lab-worker/{print; exit}'
}

# ensure_cluster — fail fast if cluster is not reachable
ensure_cluster() {
  need_cmd kubectl
  kubectl cluster-info >/dev/null 2>&1 || {
    log_err "cluster unreachable. Run 'make cluster-up' first."
    exit 1
  }
}
