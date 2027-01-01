# Changelog

## [1.0.0] - 2027-01-01
### Added
- Phase 0 read-only system discovery (`modules/system-discovery.sh`, `audit.sh`).
- Phase 1 timestamped backup & rollback manager (`modules/backup-manager.sh`, `modules/rollback-manager.sh`, `rollback.sh`).
- Phase 2 & 3 Rust GUI candidate registry & Ubuntu 22.04 / glibc 2.35 compatibility checker (`config/application-registry.json`, `modules/compatibility-check.sh`).
- Phase 4 macOS WhiteSur theme & extension preservation validator (`modules/theme-validation.sh`, `validate.sh`).
- Phase 5 real-measurement RSS/PSS/CPU benchmarking suite (`modules/benchmark-manager.sh`, `benchmark.sh`).
- Phase 7 & 8 safe alongside installer and MIME integration (`modules/application-installer.sh`, `modules/desktop-integration.sh`, `install.sh`, `uninstall.sh`).
- GitHub Actions CI workflow (`.github/workflows/ci.yml`) and automated toolkit tests (`tests/test_toolkit.sh`).
