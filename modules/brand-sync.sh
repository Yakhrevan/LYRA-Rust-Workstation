#!/usr/bin/env bash
# Reproducibly sync LYRA-Brand-System icons and user-level .desktop launchers.

set -euo pipefail
source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/common.sh"

BRAND_SYS_DIR="${PROJECT_ROOT}/../LYRA-Brand-System"
USER_ICONS="${HOME}/.local/share/icons/hicolor/scalable/apps"
USER_APPS="${HOME}/.local/share/applications"

sync_brand_assets() {
  if [[ ! -d "${BRAND_SYS_DIR}/assets/icons" ]]; then
    log_error "LYRA-Brand-System not found at ${BRAND_SYS_DIR}"
    return 1
  fi
  mkdir -p "${USER_ICONS}" "${USER_APPS}"
  cp -a "${BRAND_SYS_DIR}/assets/icons/"*.svg "${USER_ICONS}/"
  log_info "Synced LYRA SVG icons from LYRA-Brand-System -> ${USER_ICONS}"
}

if [[ "${BASH_SOURCE[0]}" == "${0}" ]]; then
  require_non_root
  sync_brand_assets
fi
