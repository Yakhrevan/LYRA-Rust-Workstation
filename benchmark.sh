#!/usr/bin/env bash
# Benchmark-only mode: measures current RAM (RSS/PSS), CPU%, and process counts.

set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "${SCRIPT_DIR}/modules/common.sh"
source "${SCRIPT_DIR}/modules/benchmark-manager.sh"
source "${SCRIPT_DIR}/modules/resource-monitor.sh"

require_non_root
run_baseline_suite
echo ""
inspect_resource_usage
