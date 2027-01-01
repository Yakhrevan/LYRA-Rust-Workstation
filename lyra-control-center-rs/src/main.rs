use eframe::egui;
use std::process::Command;

#[derive(PartialEq)]
enum Tab {
    Apps,
    System,
    Maintenance,
    About,
}

struct AppItem {
    lyra_name: &'static str,
    upstream: &'static str,
    cmd: &'static str,
    license: &'static str,
}

const APPS: &[AppItem] = &[
    AppItem { lyra_name: "LYRA Code", upstream: "Zed", cmd: "zed", license: "GPL-3.0 / Apache-2.0" },
    AppItem { lyra_name: "LYRA Clean", upstream: "Krokiet (Czkawka)", cmd: "krokiet", license: "MIT" },
    AppItem { lyra_name: "LYRA Network", upstream: "Sniffnet", cmd: "sniffnet", license: "MIT / Apache-2.0" },
    AppItem { lyra_name: "LYRA Terminal", upstream: "Alacritty", cmd: "alacritty", license: "Apache-2.0" },
    AppItem { lyra_name: "LYRA Files", upstream: "GNOME Files (Nautilus)", cmd: "nautilus", license: "GPL-3.0" },
    AppItem { lyra_name: "LYRA File Explorer", upstream: "Yazi", cmd: "yazi", license: "MIT" },
    AppItem { lyra_name: "LYRA Git", upstream: "GitUI", cmd: "gitui", license: "MIT" },
];

struct LyraControlCenter {
    tab: Tab,
    mem_summary: String,
    gpu_summary: String,
    disk_summary: String,
    cmd_output: String,
    dark_mode: bool,
}

impl Default for LyraControlCenter {
    fn default() -> Self {
        let mut s = Self {
            tab: Tab::Apps,
            mem_summary: String::new(),
            gpu_summary: String::new(),
            disk_summary: String::new(),
            cmd_output: "Ready.".into(),
            dark_mode: true,
        };
        s.refresh_metrics();
        s
    }
}

impl LyraControlCenter {
    fn run_out(prog: &str, args: &[&str]) -> String {
        Command::new(prog)
            .args(args)
            .output()
            .map(|o| String::from_utf8_lossy(&o.stdout).trim().to_string())
            .unwrap_or_else(|_| "unavailable".into())
    }

    fn refresh_metrics(&mut self) {
        self.mem_summary = Self::run_out("free", &["-h"]);
        self.gpu_summary = Self::run_out("nvidia-smi", &["--query-gpu=name,driver_version,memory.used,memory.total", "--format=csv,noheader"]);
        self.disk_summary = Self::run_out("df", &["-h", "/"]);
    }

    fn which_bin(cmd: &str) -> Option<String> {
        let home = std::env::var("HOME").unwrap_or_default();
        let local = format!("{}/.local/bin/{}", home, cmd);
        if std::path::Path::new(&local).exists() {
            return Some(local);
        }
        Command::new("which").arg(cmd).output().ok().and_then(|o| {
            if o.status.success() {
                Some(String::from_utf8_lossy(&o.stdout).trim().to_string())
            } else {
                None
            }
        })
    }
}

impl eframe::App for LyraControlCenter {
    fn update(&mut self, ctx: &egui::Context, _frame: &mut eframe::Frame) {
        ctx.set_visuals(if self.dark_mode { egui::Visuals::dark() } else { egui::Visuals::light() });

        egui::TopBottomPanel::top("header").show(ctx, |ui| {
            ui.horizontal(|ui| {
                ui.heading("LYRA Control Center");
                ui.label("— Intelligence. Engineering. Innovation.");
                ui.with_layout(egui::Layout::right_to_left(egui::Align::Center), |ui| {
                    if ui.button(if self.dark_mode { "Light" } else { "Dark" }).clicked() {
                        self.dark_mode = !self.dark_mode;
                    }
                    if ui.button("Refresh").clicked() {
                        self.refresh_metrics();
                    }
                });
            });
            ui.horizontal(|ui| {
                ui.selectable_value(&mut self.tab, Tab::Apps, "Applications");
                ui.selectable_value(&mut self.tab, Tab::System, "System & GPU");
                ui.selectable_value(&mut self.tab, Tab::Maintenance, "Backup & Validation");
                ui.selectable_value(&mut self.tab, Tab::About, "About LYRA");
            });
        });

        egui::CentralPanel::default().show(ctx, |ui| match self.tab {
            Tab::Apps => {
                egui::ScrollArea::vertical().show(ui, |ui| {
                    for app in APPS {
                        ui.group(|ui| {
                            ui.horizontal(|ui| {
                                ui.vertical(|ui| {
                                    ui.strong(app.lyra_name);
                                    ui.small(format!("Powered by {} ({})", app.upstream, app.license));
                                });
                                ui.with_layout(egui::Layout::right_to_left(egui::Align::Center), |ui| {
                                    if let Some(path) = Self::which_bin(app.cmd) {
                                        if ui.button("Launch").clicked() {
                                            let _ = Command::new(&path).spawn();
                                        }
                                        ui.label("Installed");
                                    } else {
                                        ui.label("Not installed");
                                    }
                                });
                            });
                        });
                    }
                });
            }
            Tab::System => {
                ui.heading("Memory & Swap");
                ui.monospace(&self.mem_summary);
                ui.separator();
                ui.heading("GPU");
                ui.monospace(&self.gpu_summary);
                ui.separator();
                ui.heading("Root Storage");
                ui.monospace(&self.disk_summary);
            }
            Tab::Maintenance => {
                ui.horizontal(|ui| {
                    for (lbl, arg) in [
                        ("Audit", "./audit.sh"),
                        ("Backup", "./install.sh --backup"),
                        ("Validate", "./validate.sh"),
                        ("Rollback Dry-Run", "./rollback.sh --dry-run"),
                    ] {
                        if ui.button(lbl).clicked() {
                            self.cmd_output = Self::run_out("bash", &["-c", arg]);
                        }
                    }
                });
                ui.separator();
                egui::ScrollArea::vertical().show(ui, |ui| {
                    ui.monospace(&self.cmd_output);
                });
            }
            Tab::About => {
                ui.heading("LYRA Control Center v1.0.0");
                ui.label("Developer: Yakhrevan Sriramkumar (@Yakhrevan)");
                ui.label("Publisher: LYRA Technologies");
                ui.label("Namespace: io.github.yakhrevan.lyra.ControlCenter");
                ui.label("Tagline: Intelligence. Engineering. Innovation.");
                ui.label("License: MIT");
            }
        });
    }
}

fn main() -> eframe::Result<()> {
    let options = eframe::NativeOptions {
        viewport: egui::ViewportBuilder::default().with_inner_size([880.0, 580.0]),
        ..Default::default()
    };
    eframe::run_native(
        "LYRA Control Center",
        options,
        Box::new(|_cc| Ok(Box::<LyraControlCenter>::default())),
    )
}
