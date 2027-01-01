#!/usr/bin/env bash
# Rollback mode: restores desktop configuration, MIME defaults, and launchers from backup.

set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "${SCRIPT_DIR}/modules/common.sh"
source "${SCRIPT_DIR}/modules/rollback-manager.sh"

if [[ "${1:-}" == "--dry-run" ]]; then
  export DRY_RUN=true
  shift
fi

require_non_root
restore_from_backup "${1:-}"
