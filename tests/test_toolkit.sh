#!/usr/bin/env bash
# Automated validation tests for LYRA-Rust-Workstation scripts and JSON configs.

set -euo pipefail
ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

echo "1. Checking Bash syntax across all scripts..."
for f in "${ROOT_DIR}"/*.sh "${ROOT_DIR}"/modules/*.sh "${ROOT_DIR}"/tests/*.sh; do
  bash -n "${f}"
done
echo "   [PASS] All shell scripts pass bash -n."

echo "2. Validating JSON configuration files..."
for j in "${ROOT_DIR}"/config/*.json; do
  jq empty "${j}"
done
echo "   [PASS] All JSON config files are valid."

echo "3. Checking dry-run install and rollback..."
"${ROOT_DIR}/install.sh" --app alacritty --dry-run >/dev/null
"${ROOT_DIR}/rollback.sh" --dry-run >/dev/null
echo "   [PASS] Dry-run install and rollback succeeded."
