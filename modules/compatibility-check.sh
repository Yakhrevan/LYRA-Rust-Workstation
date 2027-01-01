#!/usr/bin/env bash
# Phase 3: Compatibility validation for Ubuntu 22.04 LTS, GNOME 42, glibc 2.35, X11/Wayland, and NVIDIA.

set -euo pipefail
source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/common.sh"

check_system_compatibility() {
  log_info "Validating Ubuntu 22.04 / GNOME 42 / glibc 2.35 baseline..."
  local os_codename glibc_ver session_type arch
  os_codename="$(. /etc/os-release && echo "${VERSION_CODENAME:-unknown}")"
  glibc_ver="$(ldd --version | head -n1 | grep -oE '[0-9]+\.[0-9]+$' || echo 'unknown')"
  session_type="${XDG_SESSION_TYPE:-unknown}"
  arch="$(uname -m)"

  log_info "OS codename=${os_codename}, glibc=${glibc_ver}, session=${session_type}, arch=${arch}"
  if [[ "${os_codename}" != "jammy" ]]; then
    log_warn "Expected Ubuntu 22.04 (jammy), got ${os_codename}."
  fi

  if [[ -f "${CONFIG_DIR}/application-registry.json" ]]; then
    python3 - "${CONFIG_DIR}/application-registry.json" "${glibc_ver}" <<'PY'
import json, sys
with open(sys.argv[1]) as f:
    reg = json.load(f)
sys_glibc = tuple(int(x) for x in sys.argv[2].split(".")) if "." in sys.argv[2] else (2, 35)
for app in reg.get("applications", []):
    min_g = app.get("min_glibc", "2.35")
    g_tup = tuple(int(x) for x in min_g.split("."))
    compat = "OK" if g_tup <= sys_glibc else f"BLOCKED (needs glibc {min_g})"
    print(f"{app['id']:22s} | {app['status']:15s} | {app.get('install_method','n/a'):12s} | {compat}")
PY
  fi
}

if [[ "${BASH_SOURCE[0]}" == "${0}" ]]; then
  require_non_root
  check_system_compatibility
fi
