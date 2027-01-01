#!/usr/bin/env bash
# Phase 0: Read-only complete system discovery.
# Generates:
#   reports/system-audit.md
#   reports/installed-applications.json
#   reports/desktop-configuration.json
#   reports/resource-baseline.json
#   reports/protected-components.json

set -euo pipefail
source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/common.sh"

run_system_discovery() {
  log_info "Starting Phase 0 read-only system discovery..."

  python3 - "${REPORTS_DIR}" "${CONFIG_DIR}" <<'PY'
import json
import os
import platform
import shutil
import subprocess
import sys
from datetime import datetime, timezone

reports_dir = sys.argv[1]
config_dir = sys.argv[2]

def cmd_out(cmd):
    try:
        res = subprocess.run(cmd, stdout=subprocess.PIPE, stderr=subprocess.DEVNULL, text=True, timeout=15)
        return res.stdout.strip()
    except Exception:
        return ""

def gsettings_get(schema, key):
    out = cmd_out(["gsettings", "get", schema, key])
    return out.strip("'") if out else ""

timestamp = datetime.now(timezone.utc).isoformat()

# 1. System & Hardware
os_release = {}
if os.path.exists("/etc/os-release"):
    with open("/etc/os-release") as f:
        for line in f:
            if "=" in line:
                k, v = line.strip().split("=", 1)
                os_release[k] = v.strip('"')

kernel = platform.release()
arch = platform.machine()
gnome_ver = cmd_out(["gnome-shell", "--version"])
session_type = os.environ.get("XDG_SESSION_TYPE", "unknown")
current_desktop = os.environ.get("XDG_CURRENT_DESKTOP", "unknown")
glibc_ver = cmd_out(["bash", "-c", "ldd --version | head -n1"])
gtk3_ver = cmd_out(["dpkg-query", "-W", "-f=${Version}", "libgtk-3-0"])
gtk4_ver = cmd_out(["dpkg-query", "-W", "-f=${Version}", "libgtk-4-1"])

cpu_model = ""
for line in cmd_out(["lscpu"]).splitlines():
    if "Model name:" in line:
        cpu_model = line.split(":", 1)[1].strip()
        break

mem_info = cmd_out(["free", "-b"]).splitlines()
ram_total_b = ram_used_b = ram_avail_b = swap_total_b = swap_used_b = 0
for line in mem_info:
    parts = line.split()
    if parts and parts[0] == "Mem:":
        ram_total_b, ram_used_b = int(parts[1]), int(parts[2])
        ram_avail_b = int(parts[6]) if len(parts) > 6 else int(parts[3])
    elif parts and parts[0] == "Swap:":
        swap_total_b, swap_used_b = int(parts[1]), int(parts[2])

disk_usage = shutil.disk_usage("/")
gpu_info = cmd_out(["nvidia-smi", "--query-gpu=name,driver_version,memory.total", "--format=csv,noheader"])

# 2. Installed Applications
apt_gui_candidates = [
    "nautilus", "gedit", "eog", "evince", "totem", "rhythmbox", "shotwell",
    "gnome-terminal", "terminator", "gnome-system-monitor", "gnome-screenshot",
    "file-roller", "baobab", "gnome-calculator", "gnome-calendar", "deja-dup",
    "vlc", "gimp", "google-chrome-stable", "thunderbird", "remmina",
    "transmission-gtk", "chatgpt", "foxglove-studio", "libreoffice-writer"
]
apt_apps = []
for pkg in apt_gui_candidates:
    ver = cmd_out(["dpkg-query", "-W", "-f=${Version}", pkg])
    if ver:
        apt_apps.append({"name": pkg, "version": ver, "source": "apt"})

snap_apps = []
snap_out = cmd_out(["snap", "list"])
if snap_out:
    for line in snap_out.splitlines()[1:]:
        parts = line.split()
        if len(parts) >= 4:
            snap_apps.append({"name": parts[0], "version": parts[1], "rev": parts[2], "tracking": parts[3], "source": "snap"})

flatpak_apps = []
if shutil.which("flatpak"):
    fp_out = cmd_out(["flatpak", "list", "--app", "--columns=application,name,version"])
    for line in fp_out.splitlines():
        parts = line.split("\t")
        if parts:
            flatpak_apps.append({"id": parts[0], "name": parts[1] if len(parts) > 1 else parts[0], "version": parts[2] if len(parts) > 2 else "", "source": "flatpak"})

opt_apps = []
if os.path.isdir("/opt"):
    for entry in sorted(os.listdir("/opt")):
        opt_apps.append({"name": entry, "path": f"/opt/{entry}"})

rust_bins = []
cargo_bin = os.path.expanduser("~/.cargo/bin")
if os.path.isdir(cargo_bin):
    rust_bins = sorted(os.listdir(cargo_bin))

mime_types = [
    "inode/directory", "text/html", "x-scheme-handler/http", "x-scheme-handler/https",
    "text/plain", "image/png", "image/jpeg", "application/pdf", "video/mp4", "audio/mpeg"
]
defaults = {m: cmd_out(["xdg-mime", "query", "default", m]) for m in mime_types}

installed_data = {
    "generated_at": timestamp,
    "apt_key_gui_apps": apt_apps,
    "snap_apps": snap_apps,
    "flatpak_installed": bool(shutil.which("flatpak")),
    "flatpak_apps": flatpak_apps,
    "opt_directories": opt_apps,
    "cargo_binaries": rust_bins,
    "default_mime_associations": defaults,
}
with open(os.path.join(reports_dir, "installed-applications.json"), "w") as f:
    json.dump(installed_data, f, indent=2)

# 3. Desktop Configuration
enabled_ext = [e for e in cmd_out(["gnome-extensions", "list", "--enabled"]).splitlines() if e]
dock_favs = gsettings_get("org.gnome.shell", "favorite-apps")
desktop_cfg = {
    "generated_at": timestamp,
    "gnome_version": gnome_ver,
    "session_type": session_type,
    "current_desktop": current_desktop,
    "gtk_theme": gsettings_get("org.gnome.desktop.interface", "gtk-theme"),
    "shell_theme": gsettings_get("org.gnome.shell.extensions.user-theme", "name"),
    "icon_theme": gsettings_get("org.gnome.desktop.interface", "icon-theme"),
    "cursor_theme": gsettings_get("org.gnome.desktop.interface", "cursor-theme"),
    "font_name": gsettings_get("org.gnome.desktop.interface", "font-name"),
    "color_scheme": gsettings_get("org.gnome.desktop.interface", "color-scheme"),
    "button_layout": gsettings_get("org.gnome.desktop.wm.preferences", "button-layout"),
    "dock_position": gsettings_get("org.gnome.shell.extensions.dash-to-dock", "dock-position"),
    "dock_autohide": gsettings_get("org.gnome.shell.extensions.dash-to-dock", "autohide"),
    "dock_icon_size": gsettings_get("org.gnome.shell.extensions.dash-to-dock", "dash-max-icon-size"),
    "favorite_apps": dock_favs,
    "enabled_extensions": enabled_ext,
    "custom_themes_dir": sorted(os.listdir(os.path.expanduser("~/.themes"))) if os.path.isdir(os.path.expanduser("~/.themes")) else [],
    "custom_icons_dir": sorted(os.listdir(os.path.expanduser("~/.local/share/icons"))) if os.path.isdir(os.path.expanduser("~/.local/share/icons")) else [],
}
with open(os.path.join(reports_dir, "desktop-configuration.json"), "w") as f:
    json.dump(desktop_cfg, f, indent=2)

# 4. Resource Baseline
top_procs = []
ps_out = cmd_out(["ps", "-eo", "pid,ppid,comm,%cpu,%mem,rss", "--sort=-rss"])
for line in ps_out.splitlines()[1:21]:
    parts = line.split(None, 5)
    if len(parts) == 6:
        top_procs.append({
            "pid": int(parts[0]),
            "ppid": int(parts[1]),
            "comm": parts[2],
            "cpu_pct": float(parts[3]),
            "mem_pct": float(parts[4]),
            "rss_kb": int(parts[5]),
        })

resource_baseline = {
    "generated_at": timestamp,
    "ram_total_mb": round(ram_total_b / (1024 * 1024), 1),
    "ram_used_mb": round(ram_used_b / (1024 * 1024), 1),
    "ram_available_mb": round(ram_avail_b / (1024 * 1024), 1),
    "swap_total_mb": round(swap_total_b / (1024 * 1024), 1),
    "swap_used_mb": round(swap_used_b / (1024 * 1024), 1),
    "disk_total_gb": round(disk_usage.total / (1024**3), 1),
    "disk_free_gb": round(disk_usage.free / (1024**3), 1),
    "top_processes_by_rss": top_procs,
}
with open(os.path.join(reports_dir, "resource-baseline.json"), "w") as f:
    json.dump(resource_baseline, f, indent=2)

# 5. Protected Components
protected_tools = ["ros2", "colcon", "gazebo", "rviz2", "gcc", "g++", "cmake", "make", "python3", "git", "docker"]
found_tools = {t: shutil.which(t) for t in protected_tools}
protected_report = {
    "generated_at": timestamp,
    "ros_distros": sorted(os.listdir("/opt/ros")) if os.path.isdir("/opt/ros") else [],
    "tools": found_tools,
    "stm32_dir_present": os.path.isdir("/opt/st"),
    "nvidia_gpu": gpu_info,
    "foxglove_installed": any(a["name"] == "foxglove-studio" for a in apt_apps),
    "protected_extensions": [e for e in enabled_ext if e.startswith("lyra-")],
}
with open(os.path.join(reports_dir, "protected-components.json"), "w") as f:
    json.dump(protected_report, f, indent=2)

# 6. Markdown Summary
md = f"""# LYRA Rust Workstation — Phase 0 System Audit

Generated: `{timestamp}`

## 1. Host & OS
- **OS**: {os_release.get("PRETTY_NAME", "Ubuntu 22.04 LTS")}
- **Kernel**: `{kernel}` ({arch})
- **Desktop**: `{current_desktop}` / `{gnome_ver}` (`{session_type}`)
- **glibc**: `{glibc_ver}`
- **GTK3 / GTK4**: `{gtk3_ver}` / `{gtk4_ver}`
- **CPU**: {cpu_model} ({os.cpu_count()} threads)
- **GPU**: {gpu_info or "Integrated"}
- **RAM**: {resource_baseline["ram_used_mb"]} MiB used / {resource_baseline["ram_total_mb"]} MiB total ({resource_baseline["ram_available_mb"]} MiB available)
- **Swap**: {resource_baseline["swap_used_mb"]} MiB used / {resource_baseline["swap_total_mb"]} MiB total
- **Root Disk**: {resource_baseline["disk_free_gb"]} GiB free / {resource_baseline["disk_total_gb"]} GiB total

## 2. Preserved macOS Desktop Customization
- **GTK Theme**: `{desktop_cfg["gtk_theme"]}`
- **GNOME Shell Theme**: `{desktop_cfg["shell_theme"]}`
- **Icon Theme**: `{desktop_cfg["icon_theme"]}`
- **Cursor Theme**: `{desktop_cfg["cursor_theme"]}`
- **Window Buttons**: `{desktop_cfg["button_layout"]}`
- **Dock**: `{desktop_cfg["dock_position"]}` (autohide={desktop_cfg["dock_autohide"]}, icon-size={desktop_cfg["dock_icon_size"]})
- **Enabled Extensions**: {len(enabled_ext)} ({", ".join(enabled_ext)})

## 3. Packaging & Installed GUI Footprint
- **APT Key GUI Apps**: {len(apt_apps)} detected
- **Snap Packages**: {len(snap_apps)} installed
- **Flatpak**: {"Installed" if shutil.which("flatpak") else "Not installed"}
- **Rust / Cargo Binaries**: {len(rust_bins)} in `~/.cargo/bin`

## 4. Protected Engineering Stack
- **ROS 2**: {", ".join(protected_report["ros_distros"]) or "None"}
- **STM32 Tools**: {"Present (/opt/st)" if protected_report["stm32_dir_present"] else "Not found"}
- **Foxglove Studio**: {"Installed" if protected_report["foxglove_installed"] else "Not found"}
- **Docker**: `{found_tools.get("docker") or "Not found"}`
"""
with open(os.path.join(reports_dir, "system-audit.md"), "w") as f:
    f.write(md)

print("Phase 0 discovery reports generated successfully.")
PY
}

if [[ "${BASH_SOURCE[0]}" == "${0}" ]]; then
  require_non_root
  run_system_discovery
fi
