use eframe::egui;
use serde::Deserialize;
use std::process::Command;
use std::sync::{Arc, Mutex};
use std::time::{Duration, Instant};

#[derive(PartialEq)]
enum Tab {
    Overview,
    Applications,
    Maintenance,
    Appearance,
    Settings,
}

#[derive(Deserialize, Clone)]
struct WorkstationProduct {
    id: String,
    lyra_name: String,
    upstream: String,
    license: String,
    category: String,
}

#[derive(Deserialize)]
struct ProductsRegistry {
    workstation_products: Vec<WorkstationProduct>,
}

const FALLBACK_PRODUCTS: &str = include_str!("../../../LYRA-Brand-System/brand/products.json");

struct LyraControlCenter {
    tab: Tab,
    products: Vec<WorkstationProduct>,
    uptime: String,
    mem_summary: String,
    gpu_summary: String,
    disk_summary: String,
    net_summary: String,
    battery_summary: String,
    cmd_output: Arc<Mutex<String>>,
    cmd_running: Arc<Mutex<bool>>,
    dark_mode: bool,
    refresh_secs: u64,
    last_refresh: Instant,
}

impl Default for LyraControlCenter {
    fn default() -> Self {
        let products = Self::load_products();
        let mut s = Self {
            tab: Tab::Overview,
            products,
            uptime: String::new(),
            mem_summary: String::new(),
            gpu_summary: String::new(),
            disk_summary: String::new(),
            net_summary: String::new(),
            battery_summary: String::new(),
            cmd_output: Arc::new(Mutex::new("Ready.".into())),
            cmd_running: Arc::new(Mutex::new(false)),
            dark_mode: true,
            refresh_secs: 5,
            last_refresh: Instant::now(),
        };
        s.refresh_metrics();
        s
    }
}

impl LyraControlCenter {
    fn load_products() -> Vec<WorkstationProduct> {
        let reg: ProductsRegistry = serde_json::from_str(FALLBACK_PRODUCTS)
            .unwrap_or(ProductsRegistry { workstation_products: vec![] });
        reg.workstation_products
    }

    fn run_out(prog: &str, args: &[&str]) -> String {
        Command::new(prog)
            .args(args)
            .output()
            .map(|o| String::from_utf8_lossy(&o.stdout).trim().to_string())
            .unwrap_or_else(|_| "unavailable".into())
    }

    fn refresh_metrics(&mut self) {
        self.uptime = Self::run_out("uptime", &["-p"]);
        self.mem_summary = Self::run_out("free", &["-h"]);
        self.gpu_summary = Self::run_out(
            "nvidia-smi",
            &["--query-gpu=name,driver_version,utilization.gpu,memory.used,memory.total", "--format=csv,noheader"],
        );
        self.disk_summary = Self::run_out("df", &["-h", "/"]);
        self.net_summary = std::fs::read_to_string("/proc/net/dev")
            .map(|s| s.lines().skip(2).take(4).collect::<Vec<_>>().join("\n"))
            .unwrap_or_else(|_| "unavailable".into());
        self.battery_summary = std::fs::read_to_string("/sys/class/power_supply/BAT0/capacity")
            .map(|c| format!("BAT0: {}%", c.trim()))
            .unwrap_or_else(|_| "AC / Battery N/A".into());
        self.last_refresh = Instant::now();
    }

    fn run_nonblocking(&self, cmd: &'static str) {
        if let Ok(mut running) = self.cmd_running.lock() {
            if *running {
                return;
            }
            *running = true;
        }
        if let Ok(mut out) = self.cmd_output.lock() {
            *out = format!("Running {}...", cmd);
        }
        let out_arc = Arc::clone(&self.cmd_output);
        let run_arc = Arc::clone(&self.cmd_running);
        std::thread::spawn(move || {
            let res = Command::new("bash").args(["-c", cmd]).output();
            let text = match res {
                Ok(o) => format!("{}{}", String::from_utf8_lossy(&o.stdout), String::from_utf8_lossy(&o.stderr)),
                Err(e) => format!("Failed: {}", e),
            };
            if let Ok(mut out) = out_arc.lock() {
                *out = text;
            }
            if let Ok(mut running) = run_arc.lock() {
                *running = false;
            }
        });
    }

    fn cmd_for_id(id: &str) -> &str {
        match id {
            "alacritty" => "alacritty",
            "zed" => "zed",
            "krokiet" => "krokiet",
            "sniffnet" => "sniffnet",
            "resources" => "resources",
            "nautilus" => "nautilus",
            "loupe" => "loupe",
            "amberol" => "amberol",
            "pika-backup" => "pika-backup",
            "rustdesk" => "rustdesk",
            "yazi" => "yazi",
            "gitui" => "gitui",
            "lyra-control-center" => "lyra-control-center",
            _ => id,
        }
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
        if self.last_refresh.elapsed() >= Duration::from_secs(self.refresh_secs) {
            self.refresh_metrics();
        }
        ctx.set_visuals(if self.dark_mode { egui::Visuals::dark() } else { egui::Visuals::light() });

        egui::TopBottomPanel::top("header").show(ctx, |ui| {
            ui.horizontal(|ui| {
                ui.heading("LYRA Control Center");
                ui.label("— Intelligence. Engineering. Innovation.");
                ui.with_layout(egui::Layout::right_to_left(egui::Align::Center), |ui| {
                    if ui.button("Refresh").clicked() {
                        self.refresh_metrics();
                    }
                });
            });
            ui.horizontal(|ui| {
                ui.selectable_value(&mut self.tab, Tab::Overview, "Overview");
                ui.selectable_value(&mut self.tab, Tab::Applications, "Applications");
                ui.selectable_value(&mut self.tab, Tab::Maintenance, "Maintenance");
                ui.selectable_value(&mut self.tab, Tab::Appearance, "Appearance");
                ui.selectable_value(&mut self.tab, Tab::Settings, "Settings");
            });
        });

        egui::CentralPanel::default().show(ctx, |ui| match self.tab {
            Tab::Overview => {
                ui.label(format!("Uptime: {}  |  Power: {}", self.uptime, self.battery_summary));
                ui.separator();
                ui.strong("Memory & Swap");
                ui.monospace(&self.mem_summary);
                ui.separator();
                ui.strong("GPU & VRAM");
                ui.monospace(&self.gpu_summary);
                ui.separator();
                ui.strong("Root Disk");
                ui.monospace(&self.disk_summary);
                ui.separator();
                ui.strong("Network Interfaces (/proc/net/dev)");
                ui.monospace(&self.net_summary);
            }
            Tab::Applications => {
                egui::ScrollArea::vertical().show(ui, |ui| {
                    for app in &self.products {
                        ui.group(|ui| {
                            ui.horizontal(|ui| {
                                ui.vertical(|ui| {
                                    ui.strong(&app.lyra_name);
                                    ui.small(format!("{} • Powered by {} ({})", app.category, app.upstream, app.license));
                                });
                                ui.with_layout(egui::Layout::right_to_left(egui::Align::Center), |ui| {
                                    let bin = Self::cmd_for_id(&app.id);
                                    if let Some(path) = Self::which_bin(bin) {
                                        if app.id != "lyra-control-center" && ui.button("Launch").clicked() {
                                            let _ = Command::new(&path).spawn();
                                        }
                                        ui.label("Installed");
                                    } else {
                                        ui.label("Optional");
                                    }
                                });
                            });
                        });
                    }
                });
            }
            Tab::Maintenance => {
                let busy = *self.cmd_running.lock().unwrap();
                ui.add_enabled_ui(!busy, |ui| {
                    ui.horizontal(|ui| {
                        for (lbl, cmd) in [
                            ("Audit", "./audit.sh"),
                            ("Validate", "./validate.sh"),
                            ("Backup", "./install.sh --backup"),
                            ("Benchmark", "./benchmark.sh"),
                            ("Rollback Dry-Run", "./rollback.sh --dry-run"),
                        ] {
                            if ui.button(lbl).clicked() {
                                self.run_nonblocking(cmd);
                            }
                        }
                    });
                });
                ui.separator();
                let out_txt = self.cmd_output.lock().unwrap().clone();
                egui::ScrollArea::vertical().show(ui, |ui| {
                    ui.monospace(out_txt);
                });
            }
            Tab::Appearance => {
                ui.heading("Theme & Desktop Integration");
                ui.checkbox(&mut self.dark_mode, "Use LYRA Dark Theme");
                ui.label("Host Desktop: Ubuntu 22.04 GNOME 42.9 (LYRA-WhiteSur-Dark preserved)");
            }
            Tab::Settings => {
                ui.heading("LYRA Control Center v1.1.0");
                ui.add(egui::Slider::new(&mut self.refresh_secs, 1..=30).text("Refresh interval (s)"));
                ui.separator();
                ui.label("Brand Registry: LYRA-Brand-System v1.1.0");
                ui.label("Developer: Yakhrevan Sriramkumar (@Yakhrevan)");
                ui.label("Publisher: LYRA Technologies");
                ui.label("Namespace: io.github.yakhrevan.lyra.ControlCenter");
                ui.label("License: MIT (upstream attributions preserved per product)");
            }
        });
    }
}

fn main() -> eframe::Result<()> {
    let options = eframe::NativeOptions {
        viewport: egui::ViewportBuilder::default().with_inner_size([920.0, 620.0]),
        ..Default::default()
    };
    eframe::run_native(
        "LYRA Control Center",
        options,
        Box::new(|_cc| Ok(Box::<LyraControlCenter>::default())),
    )
}
