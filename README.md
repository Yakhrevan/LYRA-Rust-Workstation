# LYRA Rust Workstation

**Ubuntu 22.04 LTS Native Application Migration & Resource Optimization Toolkit**

`LYRA-Rust-Workstation` is a reversible, non-destructive engineering toolkit that audits an existing customized Ubuntu 22.04 LTS (GNOME 42) workstation, benchmarks baseline application memory/CPU usage, validates Rust GUI candidates for compatibility and theme preservation, and safely installs approved replacements alongside existing software.

## Core Principles

1. **System stability and security** — Never upgrade glibc, GTK, Mesa, GNOME, kernel, or NVIDIA drivers just to force an app.
2. **Preserve macOS-style desktop** — Keeps `LYRA-WhiteSur-Dark`, `LYRA-WhiteSur-cursors`, left-aligned window buttons (`close,minimize,maximize:`), `ubuntu-dock`, and all `lyra-*` GNOME extensions intact.
3. **Preserve engineering stack** — Protects ROS 2 Humble, Gazebo, RViz2, Colcon, STM32CubeIDE, CUDA/NVIDIA, Docker, Python, and SSH/Git credentials.
4. **Preserve standard Linux CLI** — Keeps Bash, GNU coreutils, and all standard commands (`ls`, `cat`, `grep`, `find`, `sed`, `awk`, `ps`, `top`, `curl`).
5. **Reversible by design** — Timestamped `dconf`, `gsettings`, `mimeapps.list`, `.desktop`, and package manifest backups before any change.

## Quick Start

```bash
# 1. Read-only system audit & compatibility check
./audit.sh

# 2. Baseline RAM (RSS/PSS) & CPU benchmarks
./benchmark.sh

# 3. Create a timestamped backup
./install.sh --backup

# 4. Dry-run an approved application install
./install.sh --app alacritty --dry-run

# 5. Validate desktop appearance, MIME defaults, and protected tools
./validate.sh

# 6. Roll back desktop settings & MIME defaults if needed
./rollback.sh
```

## Project Structure

- `config/` — Application registry, protected components, migration policy, and desktop integration expectations.
- `modules/` — Modular Bash libraries for discovery, backup, compatibility, installation, theming, benchmarking, and rollback.
- `reports/` — Generated Phase 0 audit reports (`system-audit.md`, JSON baselines).
- `docs/` — Architecture, compatibility matrix, benchmark methodology, rollback, and troubleshooting guides.
- `tests/` — Automated syntax and toolkit verification tests.
