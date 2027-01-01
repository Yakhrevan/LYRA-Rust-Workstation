#!/usr/bin/env bash
# Phase 11: Reproducible Before-and-After Benchmarking (RSS, PSS, USS, CPU%, startup latency, disk).

set -euo pipefail
source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/common.sh"

measure_pid_tree() {
  local label="$1"
  local pattern="$2"
  python3 - "${label}" "${pattern}" <<'PY'
import os, subprocess, sys

label, pattern = sys.argv[1], sys.argv[2]
res = subprocess.run(["pgrep", "-f", pattern], stdout=subprocess.PIPE, stderr=subprocess.DEVNULL, text=True)
pids = [int(p) for p in res.stdout.split() if p.isdigit() and int(p) != os.getpid()]

rss_kb = pss_kb = uss_kb = 0
cpu = 0.0
readable = 0

for pid in pids:
    ps = subprocess.run(["ps", "-p", str(pid), "-o", "%cpu=,rss="], stdout=subprocess.PIPE, stderr=subprocess.DEVNULL, text=True)
    parts = ps.stdout.split()
    if len(parts) == 2:
        cpu += float(parts[0])
        rss_kb += int(parts[1])
    smaps = f"/proc/{pid}/smaps_rollup"
    if os.path.exists(smaps):
        try:
            with open(smaps) as f:
                p_clean = p_dirty = 0
                for line in f:
                    if line.startswith("Pss:"):
                        pss_kb += int(line.split()[1])
                        readable += 1
                    elif line.startswith("Private_Clean:"):
                        p_clean = int(line.split()[1])
                    elif line.startswith("Private_Dirty:"):
                        p_dirty = int(line.split()[1])
                uss_kb += (p_clean + p_dirty)
        except PermissionError:
            pass

print(f"{label:22s} | procs={len(pids):2d} | RSS={rss_kb/1024:7.1f} MiB | PSS={pss_kb/1024 if readable else 0:7.1f} MiB | USS={uss_kb/1024 if readable else 0:7.1f} MiB | CPU={cpu:5.1f}%")
PY
}

if [[ "${BASH_SOURCE[0]}" == "${0}" ]]; then
  require_non_root
  echo "=== Live Process Memory & CPU Footprint ==="
  measure_pid_tree "Google Chrome" "/opt/google/chrome/chrome"
  measure_pid_tree "Antigravity" "/opt/Antigravity/antigravity-app"
  measure_pid_tree "ChatGPT Desktop" "/usr/lib/chatgpt/ChatGPT"
  measure_pid_tree "GNOME Shell" "/usr/bin/gnome-shell"
  measure_pid_tree "Nautilus" "/usr/bin/nautilus"
  echo ""
  echo "=== Disk Footprint of Installed Rust Apps ==="
  du -sh ~/.local/opt/zed ~/.local/opt/krokiet ~/.local/opt/sniffnet ~/.local/bin 2>/dev/null || true
fi
