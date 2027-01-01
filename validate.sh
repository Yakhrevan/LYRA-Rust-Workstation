#!/usr/bin/env bash
# Validation mode: verifies desktop theme preservation, MIME integration, and protected engineering tools.

set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "${SCRIPT_DIR}/modules/common.sh"
source "${SCRIPT_DIR}/modules/theme-validation.sh"
source "${SCRIPT_DIR}/modules/desktop-integration.sh"

require_non_root
validate_theme_preservation
validate_desktop_integration

log_info "Checking protected engineering commands..."
if [[ -f /opt/ros/humble/setup.bash ]]; then
  if bash -c 'source /opt/ros/humble/setup.bash && command -v ros2 >/dev/null 2>&1'; then
    printf '  [OK] %-10s -> /opt/ros/humble/bin/ros2\n' "ros2"
  else
    printf '  [MISSING] %-10s\n' "ros2"
  fi
fi
for tool in colcon gazebo gcc g++ cmake make python3 git docker; do
  if command -v "${tool}" >/dev/null 2>&1; then
    printf '  [OK] %-10s -> %s\n' "${tool}" "$(command -v "${tool}")"
  else
    printf '  [MISSING] %-10s\n' "${tool}"
  fi
done
