#!/usr/bin/env bash
# Phase 5: Real-measurement benchmarking framework (RSS, PSS, CPU%, startup latency, process count).
# Never fabricates numbers; measures actual running or launched process trees.

set -euo pipefail
source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/common.sh"

measure_process_pattern() {
  local label="$1"
  local pattern="$2"

  python3 - "${label}" "${pattern}" <<'PY'
import glob, os, subprocess, sys

label, pattern = sys.argv[1], sys.argv[2]
res = subprocess.run(["pgrep", "-f", pattern], stdout=subprocess.PIPE, stderr=subprocess.DEVNULL, text=True)
pids = [int(p) for p in res.stdout.split() if p.isdigit() and int(p) != os.getpid()]

total_rss_kb = 0
total_pss_kb = 0
pss_readable = 0
total_cpu = 0.0

for pid in pids:
    ps = subprocess.run(["ps", "-p", str(pid), "-o", "%cpu=,rss="], stdout=subprocess.PIPE, stderr=subprocess.DEVNULL, text=True)
    parts = ps.stdout.split()
    if len(parts) == 2:
        total_cpu += float(parts[0])
        total_rss_kb += int(parts[1])
    smaps = f"/proc/{pid}/smaps_rollup"
    if os.path.exists(smaps):
        try:
            with open(smaps) as f:
                for line in f:
                    if line.startswith("Pss:"):
                        total_pss_kb += int(line.split()[1])
                        pss_readable += 1
                        break
        except PermissionError:
            pass

print(f"{label:24s} | procs={len(pids):3d} | RSS={total_rss_kb/1024:7.1f} MiB | PSS={total_pss_kb/1024 if pss_readable else 0:7.1f} MiB | CPU={total_cpu:5.1f}%")
PY
}

benchmark_launch_cold() {
  local label="$1"
  local cmd="$2"
  local proc_pattern="$3"
  local wait_secs="${4:-3}"

  if ! command -v "${cmd%% *}" >/dev/null 2>&1; then
    log_warn "Cannot benchmark '${label}': command '${cmd%% *}' not found."
    return 0
  fi

  local t_start t_end
  t_start="$(date +%s%3N)"
  nohup "${cmd}" >/dev/null 2>&1 &
  local launched_pid=$!
  sleep "${wait_secs}"
  t_end="$(date +%s%3N)"

  measure_process_pattern "${label} (active)" "${proc_pattern}"
  echo "  -> Sample window: $((t_end - t_start)) ms (wait=${wait_secs}s)"

  if kill -0 "${launched_pid}" >/dev/null 2>&1; then
    kill "${launched_pid}" >/dev/null 2>&1 || true
    sleep 1
  fi
}

run_baseline_suite() {
  log_info "Running Phase 5 baseline measurements on existing applications..."
  echo "=== Currently Running Key Applications ==="
  measure_process_pattern "Google Chrome" "/opt/google/chrome/chrome"
  measure_process_pattern "Antigravity" "/opt/Antigravity/antigravity-app"
  measure_process_pattern "ChatGPT Desktop" "/usr/lib/chatgpt/ChatGPT"
  measure_process_pattern "GNOME Shell" "/usr/bin/gnome-shell"
  measure_process_pattern "Nautilus" "/usr/bin/nautilus"
  measure_process_pattern "VS Code" "/snap/code/"
  measure_process_pattern "GNOME Terminal" "gnome-terminal-server"
}

if [[ "${BASH_SOURCE[0]}" == "${0}" ]]; then
  require_non_root
  run_baseline_suite
fi
