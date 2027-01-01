#!/usr/bin/env bash
# Audit-only mode: runs Phase 0 read-only system discovery and Phase 3 compatibility check.

set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "${SCRIPT_DIR}/modules/common.sh"
source "${SCRIPT_DIR}/modules/system-discovery.sh"
source "${SCRIPT_DIR}/modules/compatibility-check.sh"
source "${SCRIPT_DIR}/modules/theme-validation.sh"

require_non_root
run_system_discovery
check_system_compatibility
validate_theme_preservation
