#!/usr/bin/env bash
# Safe uninstaller for migrated Rust applications (simulates removal first, never uses blanket autoremove/purge).

set -euo pipefail
source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/modules/common.sh"

require_non_root

if [[ $# -lt 1 ]]; then
  echo "Usage: $0 [--dry-run] <app_id>" >&2
  exit 1
fi

if [[ "$1" == "--dry-run" ]]; then
  export DRY_RUN=true
  shift
fi

APP_ID="$1"
log_info "Preparing safe removal for ${APP_ID} (DRY_RUN=${DRY_RUN})..."
if [[ -d "${HOME}/.local/opt/${APP_ID}" ]]; then
  if [[ "${DRY_RUN}" == "true" ]]; then
    log_info "[DRY-RUN] Would remove ${HOME}/.local/opt/${APP_ID}"
  elif confirm_action "Remove ${HOME}/.local/opt/${APP_ID}?"; then
    rm -rf "${HOME:?}/.local/opt/${APP_ID}"
    log_info "Removed ${HOME}/.local/opt/${APP_ID}"
  fi
else
  log_info "No local opt installation found for ${APP_ID}. For APT/Flatpak packages, inspect dependency impact with 'apt-get -s remove <pkg>' before removing."
fi
