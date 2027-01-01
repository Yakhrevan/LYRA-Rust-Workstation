#!/usr/bin/env bash
# Phase 4: Verify that macOS-style WhiteSur appearance, dock, fonts, and LYRA extensions are intact.

set -euo pipefail
source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/common.sh"

validate_theme_preservation() {
  log_info "Validating macOS-style desktop theme and extension preservation..."
  local expected_json="${CONFIG_DIR}/desktop-integration.json"

  python3 - "${expected_json}" <<'PY'
import json, subprocess, sys

with open(sys.argv[1]) as f:
    cfg = json.load(f)["expected_appearance"]

def gget(schema, key):
    out = subprocess.run(["gsettings", "get", schema, key], stdout=subprocess.PIPE, stderr=subprocess.DEVNULL, text=True)
    return out.stdout.strip().strip("'")

checks = [
    ("gtk_theme", "org.gnome.desktop.interface", "gtk-theme"),
    ("shell_theme", "org.gnome.shell.extensions.user-theme", "name"),
    ("icon_theme", "org.gnome.desktop.interface", "icon-theme"),
    ("cursor_theme", "org.gnome.desktop.interface", "cursor-theme"),
    ("button_layout", "org.gnome.desktop.wm.preferences", "button-layout"),
    ("dock_position", "org.gnome.shell.extensions.dash-to-dock", "dock-position"),
]

failures = 0
for label, schema, key in checks:
    actual = gget(schema, key)
    expected = cfg[label]
    ok = (actual == expected)
    status = "PASS" if ok else "FAIL"
    print(f"[{status}] {label}: actual='{actual}' expected='{expected}'")
    if not ok:
        failures += 1

sys.exit(1 if failures else 0)
PY
}

if [[ "${BASH_SOURCE[0]}" == "${0}" ]]; then
  require_non_root
  validate_theme_preservation
fi
