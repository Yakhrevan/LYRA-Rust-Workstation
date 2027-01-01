#!/usr/bin/env bash
# Main orchestrator for LYRA-Rust-Workstation.
# Supports: --audit, --dry-run, --app <id>, --backup, --status, --interactive

set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "${SCRIPT_DIR}/modules/common.sh"
source "${SCRIPT_DIR}/modules/system-discovery.sh"
source "${SCRIPT_DIR}/modules/backup-manager.sh"
source "${SCRIPT_DIR}/modules/compatibility-check.sh"
source "${SCRIPT_DIR}/modules/application-installer.sh"
source "${SCRIPT_DIR}/modules/theme-validation.sh"

usage() {
  cat <<EOF
LYRA-Rust-Workstation

Usage:
  $0 --audit                 Run read-only Phase 0 discovery and compatibility checks
  $0 --backup                Create a timestamped Phase 1 backup
  $0 --app <id> [--dry-run]  Install a single approved/optional app alongside existing apps
  $0 --status                Show current desktop theme and compatibility status
  $0 --interactive           Interactively select approved applications to install
EOF
}

require_non_root

MODE="help"
TARGET_APP=""

while [[ $# -gt 0 ]]; do
  case "$1" in
    --audit) MODE="audit"; shift ;;
    --backup) MODE="backup"; shift ;;
    --status) MODE="status"; shift ;;
    --interactive) MODE="interactive"; shift ;;
    --dry-run) export DRY_RUN=true; shift ;;
    --app) MODE="app"; TARGET_APP="${2:-}"; shift 2 ;;
    -h|--help) usage; exit 0 ;;
    *) log_error "Unknown argument: $1"; usage; exit 1 ;;
  esac
done

case "${MODE}" in
  audit)
    run_system_discovery
    check_system_compatibility
    ;;
  backup)
    create_backup
    ;;
  status)
    check_system_compatibility
    validate_theme_preservation
    ;;
  app)
    if [[ -z "${TARGET_APP}" ]]; then
      log_error "--app requires an application id"
      exit 1
    fi
    create_backup
    install_app_by_id "${TARGET_APP}"
    validate_theme_preservation
    ;;
  interactive)
    create_backup
    check_system_compatibility
    read -r -p "Enter application ID to install (or 'q' to quit): " app_choice
    if [[ "${app_choice}" != "q" && -n "${app_choice}" ]]; then
      install_app_by_id "${app_choice}"
      validate_theme_preservation
    fi
    ;;
  help)
    usage
    ;;
esac
