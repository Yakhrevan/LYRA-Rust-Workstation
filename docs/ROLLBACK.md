# Rollback & Troubleshooting

## Rollback

To restore original MIME associations, local `.desktop` launchers, GTK configs, key `gsettings`, and `dash-to-dock` settings from the latest backup:

```bash
# Preview rollback actions
./rollback.sh --dry-run

# Execute rollback
./rollback.sh
```

To restore from a specific timestamped backup:

```bash
./rollback.sh backups/backup-YYYYMMDD-HHMMSS
```

## Troubleshooting

- **Theme mismatch in GTK4/libadwaita apps**: Expected on Ubuntu 22.04 because `LYRA-WhiteSur-Dark` is a GTK3/Shell theme and global GTK4 overrides are intentionally disabled.
- **Flatpak apps not available**: `flatpak` is not installed by default on this workstation. Install `flatpak` and add `flathub` only if you want `Resources`, `Loupe`, `Amberol`, or `Pika Backup`.
- **Nautilus fallback**: Never remove `nautilus`; `ding@rastersoft.com` desktop icons and GNOME file-chooser portals depend on it.
