#!/usr/bin/env bash
# Common logging, error handling, and safety utilities for LYRA-Rust-Workstation.

set -euo pipefail

PROJECT_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
CONFIG_DIR="${PROJECT_ROOT}/config"
REPORTS_DIR="${PROJECT_ROOT}/reports"
BACKUPS_DIR="${PROJECT_ROOT}/backups"
LOGS_DIR="${PROJECT_ROOT}/logs"

mkdir -p "${REPORTS_DIR}" "${BACKUPS_DIR}" "${LOGS_DIR}"

LOG_FILE="${LOGS_DIR}/lyra-workstation-$(date +%Y%m%d).log"
DRY_RUN="${DRY_RUN:-false}"

log_info() {
  local msg="$1"
  printf '[INFO]  %s %s\n' "$(date '+%Y-%m-%d %H:%M:%S')" "${msg}" | tee -a "${LOG_FILE}" >&2
}

log_warn() {
  local msg="$1"
  printf '[WARN]  %s %s\n' "$(date '+%Y-%m-%d %H:%M:%S')" "${msg}" | tee -a "${LOG_FILE}" >&2
}

log_error() {
  local msg="$1"
  printf '[ERROR] %s %s\n' "$(date '+%Y-%m-%d %H:%M:%S')" "${msg}" | tee -a "${LOG_FILE}" >&2
}

require_non_root() {
  if [[ "${EUID:-$(id -u)}" -eq 0 ]]; then
    log_error "Do not run the entire LYRA-Rust-Workstation toolkit as root. Run as your normal user; sudo is requested only for specific operations."
    exit 1
  fi
}

require_cmd() {
  local cmd="$1"
  if ! command -v "${cmd}" >/dev/null 2>&1; then
    log_error "Required command not found: ${cmd}"
    return 1
  fi
}

run_cmd() {
  if [[ "${DRY_RUN}" == "true" ]]; then
    log_info "[DRY-RUN] $*"
    return 0
  fi
  "$@"
}

confirm_action() {
  local prompt="$1"
  if [[ "${AUTO_CONFIRM:-false}" == "true" ]]; then
    return 0
  fi
  read -r -p "${prompt} [y/N] " reply
  case "${reply}" in
    [yY][eE][sS]|[yY]) return 0 ;;
    *) return 1 ;;
  esac
}
