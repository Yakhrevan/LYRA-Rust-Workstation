#!/usr/bin/env bash
# Phase 1 & 10: Tested rollback mechanism restoring MIME defaults, desktop launchers, GTK, and dconf.

set -euo pipefail
source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/common.sh"

restore_from_backup() {
  local backup_dir="${1:-${BACKUPS_DIR}/latest}"
  if [[ -L "${backup_dir}" ]]; then
    backup_dir="$(readlink -f "${backup_dir}")"
  fi

  if [[ ! -d "${backup_dir}" ]]; then
    log_error "Backup directory not found: ${backup_dir}"
    exit 1
  fi

  log_info "Preparing rollback from backup: ${backup_dir} (DRY_RUN=${DRY_RUN})"
  if [[ "${DRY_RUN}" == "true" ]]; then
    log_info "[DRY-RUN] Would restore MIME defaults, local desktop launchers, GTK configs, and key GSettings from ${backup_dir}."
    return 0
  fi

  if ! confirm_action "Restore desktop configuration, MIME defaults, and launchers from ${backup_dir}?"; then
    log_info "Rollback cancelled by user."
    return 0
  fi

  # 1. Restore MIME associations
  if [[ -f "${backup_dir}/mime/mimeapps.list" ]]; then
    mkdir -p "${HOME}/.config"
    cp -a "${backup_dir}/mime/mimeapps.list" "${HOME}/.config/mimeapps.list"
    log_info "Restored ~/.config/mimeapps.list"
  fi

  # 2. Restore local desktop launchers
  if [[ -d "${backup_dir}/applications/applications" ]]; then
    mkdir -p "${HOME}/.local/share/applications"
    cp -a "${backup_dir}/applications/applications/." "${HOME}/.local/share/applications/"
    log_info "Restored ~/.local/share/applications"
  fi

  # 3. Restore GTK configs
  if [[ -d "${backup_dir}/gtk/gtk-3.0" ]]; then
    cp -a "${backup_dir}/gtk/gtk-3.0/." "${HOME}/.config/gtk-3.0/"
    log_info "Restored ~/.config/gtk-3.0"
  fi
  if [[ -d "${backup_dir}/gtk/gtk-4.0" ]]; then
    cp -a "${backup_dir}/gtk/gtk-4.0/." "${HOME}/.config/gtk-4.0/"
    log_info "Restored ~/.config/gtk-4.0"
  fi

  # 4. Restore key GSettings
  if [[ -f "${backup_dir}/dconf/gsettings-key-values.txt" ]]; then
    while read -r schema key val; do
      [[ -z "${schema}" || "${val}" == "UNSET" ]] && continue
      gsettings set "${schema}" "${key}" "${val}" 2>/dev/null || true
    done < "${backup_dir}/dconf/gsettings-key-values.txt"
    log_info "Restored key GSettings values"
  fi

  # 5. Restore dash-to-dock dconf
  if [[ -f "${backup_dir}/dconf/dash-to-dock.ini" ]]; then
    dconf load /org/gnome/shell/extensions/dash-to-dock/ < "${backup_dir}/dconf/dash-to-dock.ini"
    log_info "Restored dash-to-dock dconf settings"
  fi

  log_info "Rollback completed successfully."
}

if [[ "${BASH_SOURCE[0]}" == "${0}" ]]; then
  require_non_root
  restore_from_backup "${1:-}"
fi
