#!/usr/bin/env python3
"""LYRA Control Center — Native GTK3 Workstation Application & Resource Manager.

Inherits LYRA-WhiteSur-Dark and macOS window controls natively without a background daemon.
Developer: Yakhrevan Sriramkumar (LYRA Technologies)
"""

import json
import os
import shutil
import subprocess
import gi

gi.require_version("Gtk", "3.0")
from gi.repository import Gtk, GLib

PROJECT_ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
REGISTRY_PATH = os.path.join(PROJECT_ROOT, "config", "application-registry.json")

LYRA_NAMES = {
    "alacritty": ("LYRA Terminal", "Alacritty", "alacritty"),
    "zed": ("LYRA Code", "Zed", "zed"),
    "krokiet": ("LYRA Clean", "Krokiet / Czkawka", "krokiet"),
    "sniffnet": ("LYRA Network", "Sniffnet", "sniffnet"),
    "resources": ("LYRA Monitor", "Resources", "resources"),
    "loupe": ("LYRA Photos", "Loupe", "loupe"),
    "amberol": ("LYRA Music", "Amberol", "amberol"),
    "pika-backup": ("LYRA Backup", "Pika Backup", "pika-backup"),
    "rustdesk": ("LYRA Remote", "RustDesk", "rustdesk"),
    "nautilus-retain": ("LYRA Files", "GNOME Files (Nautilus)", "nautilus"),
}


class LyraControlCenter(Gtk.Window):
    def __init__(self):
        super().__init__(title="LYRA Control Center")
        self.set_default_size(900, 620)
        self.set_border_width(12)

        header = Gtk.HeaderBar(title="LYRA Control Center", subtitle="Intelligence. Engineering. Innovation.")
        header.set_show_close_button(True)

        about_btn = Gtk.Button(label="About")
        about_btn.connect("clicked", self.on_about)
        header.pack_end(about_btn)

        refresh_btn = Gtk.Button(label="Refresh")
        refresh_btn.connect("clicked", lambda *_: self.refresh_all())
        header.pack_end(refresh_btn)
        self.set_titlebar(header)

        vbox = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=10)
        self.add(vbox)

        # System Resource Summary Banner
        self.sys_label = Gtk.Label(xalign=0)
        vbox.pack_start(self.sys_label, False, False, 4)

        # Notebook tabs
        notebook = Gtk.Notebook()
        vbox.pack_start(notebook, True, True, 0)

        # Tab 1: Applications
        scrolled = Gtk.ScrolledWindow()
        self.app_box = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=8)
        self.app_box.set_border_width(8)
        scrolled.add(self.app_box)
        notebook.append_page(scrolled, Gtk.Label(label="Applications"))

        # Tab 2: Workstation Actions
        actions_box = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=10)
        actions_box.set_border_width(12)
        for label, script in [
            ("Run System Audit (Phase 0)", "./audit.sh"),
            ("Create Timestamped Backup", "./install.sh --backup"),
            ("Run Desktop & Engineering Validation", "./validate.sh"),
            ("Run Resource Benchmark", "./benchmark.sh"),
            ("Preview Rollback (Dry Run)", "./rollback.sh --dry-run"),
        ]:
            btn = Gtk.Button(label=label)
            btn.connect("clicked", self.on_run_script, script)
            actions_box.pack_start(btn, False, False, 0)

        self.output_view = Gtk.TextView(editable=False, monospace=True)
        out_scroll = Gtk.ScrolledWindow()
        out_scroll.add(self.output_view)
        actions_box.pack_start(out_scroll, True, True, 0)
        notebook.append_page(actions_box, Gtk.Label(label="Maintenance & Rollback"))

        self.refresh_all()

    def refresh_all(self):
        # Update RAM/Swap summary
        try:
            mem = subprocess.check_output(["free", "-m"], text=True).splitlines()
            m_parts = mem[1].split()
            s_parts = mem[2].split()
            self.sys_label.set_markup(
                f"<b>System Memory:</b> {m_parts[2]} MiB used / {m_parts[1]} MiB total "
                f"({m_parts[6]} MiB available)  |  <b>Swap:</b> {s_parts[2]} / {s_parts[1]} MiB"
            )
        except Exception:
            self.sys_label.set_text("System Memory: unavailable")

        for child in self.app_box.get_children():
            self.app_box.remove(child)

        try:
            with open(REGISTRY_PATH) as f:
                apps = json.load(f).get("applications", [])
        except Exception:
            apps = []

        for app in apps:
            app_id = app["id"]
            lyra_name, upstream, cmd = LYRA_NAMES.get(app_id, (app.get("candidate", app_id), app.get("candidate", ""), app_id))
            installed_path = shutil.which(cmd) or (os.path.expanduser(f"~/.local/bin/{cmd}") if os.path.exists(os.path.expanduser(f"~/.local/bin/{cmd}")) else None)

            row = Gtk.Box(orientation=Gtk.Orientation.HORIZONTAL, spacing=12)
            info = Gtk.Label(xalign=0)
            status_badge = "Installed" if installed_path else app.get("status", "OPTIONAL")
            info.set_markup(
                f"<b>{GLib.markup_escape_text(lyra_name)}</b>  "
                f"<small>({GLib.markup_escape_text(app.get('category', ''))} • Powered by {GLib.markup_escape_text(upstream)})</small>\n"
                f"<small>Status: {GLib.markup_escape_text(status_badge)} | {GLib.markup_escape_text(app.get('notes', ''))}</small>"
            )
            info.set_line_wrap(True)
            row.pack_start(info, True, True, 0)

            if installed_path:
                launch_btn = Gtk.Button(label="Launch")
                launch_btn.connect("clicked", lambda _, p=installed_path: subprocess.Popen([p]))
                row.pack_end(launch_btn, False, False, 0)

            self.app_box.pack_start(row, False, False, 4)
            self.app_box.pack_start(Gtk.Separator(), False, False, 0)

        self.app_box.show_all()

    def on_run_script(self, _btn, cmd):
        try:
            res = subprocess.run(cmd.split(), cwd=PROJECT_ROOT, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True, timeout=30)
            self.output_view.get_buffer().set_text(res.stdout)
        except Exception as exc:
            self.output_view.get_buffer().set_text(str(exc))

    def on_about(self, _btn):
        dlg = Gtk.AboutDialog(transient_for=self, modal=True)
        dlg.set_program_name("LYRA Control Center")
        dlg.set_version("1.0.0")
        dlg.set_comments("Intelligence. Engineering. Innovation.\nPublisher: LYRA Technologies")
        dlg.set_authors(["Yakhrevan Sriramkumar (@Yakhrevan)"])
        dlg.set_website("https://github.com/Yakhrevan/LYRA-Rust-Workstation")
        dlg.set_license_type(Gtk.License.MIT_X11)
        dlg.run()
        dlg.destroy()


if __name__ == "__main__":
    win = LyraControlCenter()
    win.connect("destroy", Gtk.main_quit)
    win.show_all()
    Gtk.main()
