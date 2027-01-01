#!/usr/bin/env bash
# Phase 8: Desktop integration (MIME associations, .desktop validation, Nautilus fallback guard).

set -euo pipefail
source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/common.sh"

set_mime_default() {
  local desktop_file="$1"
  local mime_type="$2"

  if [[ "${mime_type}" == "inode/directory" ]]; then
    log_warn "Nautilus fallback policy: verify desktop icons and GNOME extensions before changing inode/directory."
  fi

  if [[ "${DRY_RUN}" == "true" ]]; then
    log_info "[DRY-RUN] Would set ${mime_type} -> ${desktop_file}"
    return 0
  fi

  if confirm_action "Set default handler for ${mime_type} to ${desktop_file}?"; then
    xdg-mime default "${desktop_file}" "${mime_type}"
    log_info "Updated ${mime_type} -> ${desktop_file}"
  fi
}

validate_desktop_integration() {
  log_info "Checking MIME defaults and desktop launcher resolution..."
  for m in inode/directory text/html x-scheme-handler/http x-scheme-handler/https text/plain image/png image/jpeg application/pdf video/mp4 audio/mpeg; do
    printf '  %-28s -> %s\n' "${m}" "$(xdg-mime query default "${m}" 2>/dev/null || echo 'NONE')"
  done
}

if [[ "${BASH_SOURCE[0]}" == "${0}" ]]; then
  require_non_root
  validate_desktop_integration
fi
