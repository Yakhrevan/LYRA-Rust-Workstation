# Compatibility & Selection Matrix (Ubuntu 22.04 LTS / GNOME 42.9 / X11)

| Category | Existing App | Rust Candidate | Language / UI | Status | Install Method | Rationale |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| Terminal | GNOME Terminal 3.44 | **Alacritty** | Rust / winit+OpenGL | **APPROVED** | `apt` | Native Ubuntu 22.04 package, minimal RAM, preserves Bash & ROS 2 sourcing. |
| Terminal | GNOME Terminal / Terminator | **WezTerm** | Rust / OpenGL+EGL | **OPTIONAL** | GitHub `.deb` | Native tabs/splits & Lua config; slightly heavier than Alacritty. |
| Code Editor | Gedit 41 / VS Code | **Zed** | Rust / GPUI | **APPROVED** | Official tarball | Requires glibc >= 2.31 (2.35 present); fast editor. Retain VS Code for ROS 2/STM32 extensions. |
| Code Editor | VS Code | **Lapce** | Rust / Floem | **OPTIONAL** | GitHub tarball | Compatible, but smaller extension/LSP ecosystem than Zed/VS Code. |
| File Cleanup | None | **Krokiet** | Rust / Slint | **APPROVED** | GitHub binary | Czkawka successor; targets Ubuntu 22.04+. Never auto-deletes files. |
| Network Monitor | None | **Sniffnet** | Rust / Iced | **OPTIONAL** | GitHub `.deb` | Complements Wireshark; requires `libpcap0.8`. |
| Remote Desktop | Remmina | **RustDesk** | Rust / Flutter | **OPTIONAL** | GitHub `.deb` | Works well on X11; unattended access disabled by default. |
| System Monitor | GNOME System Monitor | **Resources** | Rust / GTK4+libadwaita | **OPTIONAL** | Flatpak | Excellent GPU/CPU UI, but Flatpak is not installed (adds runtime overhead). |
| Image Viewer | Eye of GNOME (eog) | **Loupe** | Rust / GTK4+libadwaita | **OPTIONAL** | Flatpak | Requires Flatpak + newer GNOME runtime on Ubuntu 22.04. |
| Multimedia | Rhythmbox / Totem | **Amberol** | Rust / GTK4+libadwaita | **OPTIONAL** | Flatpak | Audio-only; retain Totem/VLC for video codecs. |
| Backup | Deja Dup 42.9 | **Pika Backup** | Rust / GTK4+libadwaita | **OPTIONAL** | Flatpak | BorgBackup UI; requires Flatpak. |
| File Manager | Nautilus 42.6 | **COSMIC Files / Spacedrive** | Rust / Iced or Tauri | **RETAIN ORIGINAL** | — | Nautilus uses only 23 MiB PSS, matches WhiteSur natively, and supports `ding@rastersoft.com`. |
| Web Browser | Chrome 158 / Firefox 161 | **Servo / Ladybird** | Rust / C++ | **EXPERIMENTAL** | — | Servo is an embeddable engine; Ladybird is C++ alpha. Retain Chrome/Firefox. |
