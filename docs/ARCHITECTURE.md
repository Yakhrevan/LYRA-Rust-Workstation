# Architecture

`LYRA-Rust-Workstation` is organized into independent, single-responsibility Bash modules sourced by top-level CLI entrypoints:

- `modules/common.sh`: Logging, non-root enforcement, `DRY_RUN` command wrapper, and interactive confirmation prompts.
- `modules/system-discovery.sh`: Read-only inspection of OS, GNOME 42, X11/Wayland, hardware, APT/Snap/Flatpak/Cargo apps, MIME defaults, and protected engineering tools.
- `modules/backup-manager.sh`: Non-overwriting timestamped snapshots of `dconf`, `gsettings`, `mimeapps.list`, `.desktop` launchers, GTK configs, and package manifests.
- `modules/compatibility-check.sh`: Validates glibc 2.35, Ubuntu 22.04 (`jammy`), and packaging availability against `config/application-registry.json`.
- `modules/application-installer.sh`: Installs approved apps alongside existing software with SHA-256 verification when configured.
- `modules/desktop-integration.sh`: Manages `xdg-mime` defaults with explicit Nautilus fallback guards.
- `modules/theme-validation.sh`: Verifies `LYRA-WhiteSur-Dark` GTK/Shell themes, icons, cursors, window button layout, and dock position.
- `modules/benchmark-manager.sh`: Measures live process-tree RSS, PSS (`/proc/<pid>/smaps_rollup`), CPU%, and process counts.
- `modules/rollback-manager.sh`: Restores backed-up desktop configuration, MIME associations, and launchers.
