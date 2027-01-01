#!/usr/bin/env bash
# Phase 7 & 9: Safe user-space Rust CLI & GUI tarball installer with transaction logging and SHA-256 verification.

set -euo pipefail
source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/common.sh"

TX_LOG="${LOGS_DIR}/transactions.jsonl"

record_tx() {
  local action="$1"
  local target="$2"
  local version="$3"
  local detail="$4"
  printf '{"timestamp":"%s","action":"%s","target":"%s","version":"%s","detail":"%s"}\n' \
    "$(date -Iseconds)" "${action}" "${target}" "${version}" "${detail}" >> "${TX_LOG}"
}

install_github_tarball_bin() {
  local name="$1"
  local url="$2"
  local bin_name="$3"
  local version="$4"
  local sha_url="${5:-}"

  local dest_bin="${HOME}/.local/bin"
  mkdir -p "${dest_bin}"

  if [[ -x "${dest_bin}/${bin_name}" ]]; then
    log_info "${name} already installed at ${dest_bin}/${bin_name}, skipping."
    return 0
  fi

  local tmp_dir
  tmp_dir="$(mktemp -d)"
  trap 'rm -rf "${tmp_dir}"' RETURN

  local archive
  archive="${tmp_dir}/$(basename "${url}")"
  log_info "Downloading ${name} (${version}) from ${url}..."
  curl -fL --retry 3 -sS -o "${archive}" "${url}"

  if [[ -n "${sha_url}" ]]; then
    local sha_file="${tmp_dir}/expected.sha256"
    curl -fL --retry 3 -sS -o "${sha_file}" "${sha_url}"
    local expected
    expected="$(awk '{print $1}' "${sha_file}" | head -n1)"
    echo "${expected}  ${archive}" | sha256sum -c -
    log_info "Verified SHA-256 for ${name}"
  fi

  case "${archive}" in
    *.tar.gz|*.tgz)
      tar -xzf "${archive}" -C "${tmp_dir}"
      ;;
    *.tar.xz)
      tar -xJf "${archive}" -C "${tmp_dir}"
      ;;
    *.zip)
      unzip -q -o "${archive}" -d "${tmp_dir}"
      ;;
    *)
      # Raw single binary (e.g., jaq)
      chmod +x "${archive}"
      cp "${archive}" "${dest_bin}/${bin_name}"
      record_tx "install_cli" "${name}" "${version}" "${dest_bin}/${bin_name}"
      return 0
      ;;
  esac

  local found_bin
  found_bin="$(find "${tmp_dir}" -type f -name "${bin_name}" | head -n1)"
  if [[ -z "${found_bin}" ]]; then
    log_error "Binary '${bin_name}' not found inside archive for ${name}"
    return 1
  fi

  install -m 0755 "${found_bin}" "${dest_bin}/${bin_name}"
  record_tx "install_cli" "${name}" "${version}" "${dest_bin}/${bin_name}"
  log_info "Installed ${name} -> ${dest_bin}/${bin_name}"
}
