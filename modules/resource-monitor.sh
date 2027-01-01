#!/usr/bin/env bash
# Phase 9: Read-only resource & background process inspection.

set -euo pipefail
source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/common.sh"

inspect_resource_usage() {
  log_info "Capturing current system RAM, swap, and top process-tree footprint..."
  free -m
  echo ""
  ps -eo pid,ppid,comm,%cpu,%mem,rss --sort=-rss | head -n 20
}

if [[ "${BASH_SOURCE[0]}" == "${0}" ]]; then
  require_non_root
  inspect_resource_usage
fi
