#!/usr/bin/env bash
# Phase 7: Safe alongside installation with checksum verification and dry-run support.

set -euo pipefail
source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/common.sh"

install_app_by_id() {
  local app_id="$1"
  local registry="${CONFIG_DIR}/application-registry.json"

  if [[ ! -f "${registry}" ]]; then
    log_error "Missing application registry: ${registry}"
    return 1
  fi

  local app_json
  app_json="$(jq -c --arg id "${app_id}" '.applications[] | select(.id == $id)' "${registry}")"
  if [[ -z "${app_json}" ]]; then
    log_error "Application ID not found in registry: ${app_id}"
    return 1
  fi

  local status method
  status="$(echo "${app_json}" | jq -r '.status')"
  method="$(echo "${app_json}" | jq -r '.install_method')"

  if [[ "${status}" != "APPROVED" && "${status}" != "OPTIONAL" ]]; then
    log_warn "Skipping ${app_id}: status is ${status} (not APPROVED or OPTIONAL)."
    return 0
  fi

  log_info "Preparing to install ${app_id} via ${method} (DRY_RUN=${DRY_RUN})..."
  if [[ "${DRY_RUN}" == "true" ]]; then
    log_info "[DRY-RUN] Would verify authenticity and install ${app_id} (${method}) alongside existing apps."
    return 0
  fi

  if ! confirm_action "Install ${app_id} (${method}) alongside existing applications?"; then
    log_info "User declined installation of ${app_id}."
    return 0
  fi

  case "${method}" in
    tarball_github|deb_github)
      local url sha256
      url="$(echo "${app_json}" | jq -r '.artifact_url // empty')"
      sha256="$(echo "${app_json}" | jq -r '.sha256 // empty')"
      if [[ -z "${url}" ]]; then
        log_error "No artifact_url configured for ${app_id}."
        return 1
      fi
      local tmp_dir
      tmp_dir="$(mktemp -d)"
      trap 'rm -rf "${tmp_dir}"' RETURN
      local fname="${tmp_dir}/$(basename "${url}")"
      log_info "Downloading ${url}..."
      curl -fL --retry 3 -o "${fname}" "${url}"
      if [[ -n "${sha256}" && "${sha256}" != "null" ]]; then
        echo "${sha256}  ${fname}" | sha256sum -c -
      else
        log_warn "No pinned sha256 for ${app_id}; verify release checksum manually."
      fi
      if [[ "${method}" == "deb_github" ]]; then
        sudo apt-get install -y "${fname}"
      else
        mkdir -p "${HOME}/.local/opt/${app_id}"
        tar -xf "${fname}" -C "${HOME}/.local/opt/${app_id}"
      fi
      ;;
    apt)
      local pkg
      pkg="$(echo "${app_json}" | jq -r '.package_name')"
      sudo apt-get update
      sudo apt-get install -y "${pkg}"
      ;;
    flatpak)
      local fid
      fid="$(echo "${app_json}" | jq -r '.flatpak_id')"
      if ! command -v flatpak >/dev/null 2>&1; then
        log_error "Flatpak is not installed on this system. Install flatpak or choose a native package."
        return 1
      fi
      flatpak install -y flathub "${fid}"
      ;;
    *)
      log_error "Unsupported install_method: ${method}"
      return 1
      ;;
  esac

  log_info "Completed installation step for ${app_id}."
}

if [[ "${BASH_SOURCE[0]}" == "${0}" ]]; then
  require_non_root
  if [[ $# -lt 1 ]]; then
    echo "Usage: $0 <app_id>" >&2
    exit 1
  fi
  install_app_by_id "$1"
fi
