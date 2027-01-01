#!/usr/bin/env bash
# Phase 1: Timestamped, non-destructive backup of GNOME, GTK, MIME, themes, and package manifests.

set -euo pipefail
source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/common.sh"

create_backup() {
  local stamp
  stamp="$(date +%Y%m%d-%H%M%S)"
  local dest="${BACKUPS_DIR}/backup-${stamp}"

  if [[ -e "${dest}" ]]; then
    log_error "Backup directory already exists: ${dest}. Refusing to overwrite."
    exit 1
  fi

  log_info "Creating timestamped backup at ${dest}..."
  if [[ "${DRY_RUN}" == "true" ]]; then
    log_info "[DRY-RUN] Would create ${dest} and back up dconf, gsettings, MIME, desktop files, GTK, extensions, and package manifests."
    return 0
  fi

  mkdir -p "${dest}"/{dconf,gtk,mime,applications,autostart,extensions,themes,manifests}

  # dconf full dump
  dconf dump / > "${dest}/dconf/dconf-full.ini" 2>/dev/null || true
  dconf dump /org/gnome/shell/extensions/dash-to-dock/ > "${dest}/dconf/dash-to-dock.ini" 2>/dev/null || true

  # Key GSettings snapshot
  {
    for pair in \
      "org.gnome.desktop.interface gtk-theme" \
      "org.gnome.desktop.interface icon-theme" \
      "org.gnome.desktop.interface cursor-theme" \
      "org.gnome.desktop.interface font-name" \
      "org.gnome.desktop.interface color-scheme" \
      "org.gnome.desktop.wm.preferences button-layout" \
      "org.gnome.shell favorite-apps" \
      "org.gnome.shell.extensions.user-theme name"; do
      schema="${pair%% *}"
      key="${pair#* }"
      val="$(gsettings get "${schema}" "${key}" 2>/dev/null || echo 'UNSET')"
      printf '%s %s %s\n' "${schema}" "${key}" "${val}"
    done
  } > "${dest}/dconf/gsettings-key-values.txt"

  # Enabled extensions
  gnome-extensions list --enabled > "${dest}/extensions/enabled-extensions.txt" 2>/dev/null || true

  # GTK & MIME & local desktop launchers & autostart
  if [[ -d "${HOME}/.config/gtk-3.0" ]]; then cp -a "${HOME}/.config/gtk-3.0" "${dest}/gtk/" || true; fi
  if [[ -d "${HOME}/.config/gtk-4.0" ]]; then cp -a "${HOME}/.config/gtk-4.0" "${dest}/gtk/" || true; fi
  if [[ -f "${HOME}/.config/mimeapps.list" ]]; then cp -a "${HOME}/.config/mimeapps.list" "${dest}/mime/" || true; fi
  if [[ -d "${HOME}/.local/share/applications" ]]; then cp -a "${HOME}/.local/share/applications" "${dest}/applications/" || true; fi
  if [[ -d "${HOME}/.config/autostart" ]]; then cp -a "${HOME}/.config/autostart" "${dest}/autostart/" || true; fi

  # Package manifests
  dpkg-query -W -f='${Package}\t${Version}\n' > "${dest}/manifests/apt-packages.tsv" 2>/dev/null || true
  snap list > "${dest}/manifests/snap-packages.txt" 2>/dev/null || true
  if command -v flatpak >/dev/null 2>&1; then
    flatpak list --app > "${dest}/manifests/flatpak-apps.txt" 2>/dev/null || true
  fi

  # Symlink latest pointer for convenience (never overwrites actual backup dirs)
  ln -sfn "${dest}" "${BACKUPS_DIR}/latest"
  log_info "Backup completed: ${dest}"
  printf '%s\n' "${dest}"
}

if [[ "${BASH_SOURCE[0]}" == "${0}" ]]; then
  require_non_root
  create_backup
fi
