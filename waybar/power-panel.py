#!/usr/bin/env python3
import subprocess

import gi

gi.require_version("Gdk", "4.0")
gi.require_version("Gtk", "4.0")
from gi.repository import Gdk, GLib, Gtk  # noqa: E402

BATTERY = "/sys/class/power_supply/BAT1"
UPOWER_BATTERY = "/org/freedesktop/UPower/devices/battery_BAT1"
NIGHT_LIGHT_TEMPERATURE = "4500"
REFRESH_SECONDS = 2

PROFILES = [
    ("power-saver", "", "Saver"),
    ("balanced", "", "Balanced"),
    ("performance", "", "Performance"),
]
BATTERY_ICONS = ["", "", "", "", ""]
PLUG_ICON = ""
SUN_ICON = ""
MOON_ICON = ""

CSS = """
window {
    background-color: #1e1e2e;
    color: #cdd6f4;
    font-family: "JetBrainsMono Nerd Font";
    font-size: 11pt;
}
.big { font-size: 22pt; font-weight: bold; }
.icon { font-size: 18pt; }
.dim { color: #a6adc8; }
.heading { color: #89b4fa; font-size: 9pt; font-weight: bold; }
button.profile {
    background-color: #313244;
    background-image: none;
    color: #cdd6f4;
    border: none;
    box-shadow: none;
    border-radius: 8px;
    padding: 6px 10px;
}
button.profile:hover { background-color: #45475a; }
button.profile:checked { background-color: #89b4fa; color: #1e1e2e; }
scale trough {
    background-color: #45475a;
    background-image: none;
    border: none;
    border-radius: 3px;
    min-height: 6px;
}
scale highlight {
    background-color: #89b4fa;
    background-image: none;
    border: none;
    border-radius: 3px;
    margin: 0;
    min-height: 6px;
}
scale slider {
    background-color: #cdd6f4;
    background-image: none;
    border: none;
    box-shadow: none;
    border-radius: 50%;
    min-width: 16px;
    min-height: 16px;
    margin: -5px;
}
switch {
    background-color: #45475a;
    background-image: none;
    border: none;
}
switch:checked { background-color: #89b4fa; }
switch slider {
    background-color: #cdd6f4;
    background-image: none;
    border: none;
    box-shadow: none;
}
"""


def run(*args):
    return subprocess.run(args, capture_output=True, text=True, check=False).stdout.strip()


def read_battery():
    try:
        with open(f"{BATTERY}/capacity") as f:
            capacity = int(f.read().strip())
        with open(f"{BATTERY}/status") as f:
            status = f.read().strip()
    except OSError:
        return None, "No battery", ""

    time_left = ""
    for line in run("upower", "-i", UPOWER_BATTERY).splitlines():
        key, _, value = line.strip().partition(":")
        if key in ("time to empty", "time to full"):
            time_left = f"{value.strip()} {'left' if key == 'time to empty' else 'to full'}"
    return capacity, status, time_left


def battery_icon(capacity, status):
    if status in ("Charging", "Full"):
        return PLUG_ICON
    return BATTERY_ICONS[min(capacity * len(BATTERY_ICONS) // 100, len(BATTERY_ICONS) - 1)]


def read_brightness():
    parts = run("brightnessctl", "-m", "info").split(",")
    if len(parts) < 4:
        return None
    return int(parts[3].rstrip("%"))


def night_light_on():
    return subprocess.run(["pgrep", "-x", "hyprsunset"], capture_output=True).returncode == 0


def section(text):
    label = Gtk.Label(label=text, xalign=0)
    label.add_css_class("heading")
    return label


class PowerPanel(Gtk.ApplicationWindow):
    def __init__(self, app):
        super().__init__(application=app, title="Power")
        self.set_resizable(False)
        self.was_active = False
        self.updating = False
        self.brightness_timer = None

        box = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=10)
        for side in ("top", "bottom", "start", "end"):
            getattr(box, f"set_margin_{side}")(16)
        self.set_child(box)

        battery_row = Gtk.Box(spacing=12)
        self.battery_icon = Gtk.Label()
        self.battery_icon.add_css_class("icon")
        self.battery_percent = Gtk.Label(xalign=0)
        self.battery_percent.add_css_class("big")
        self.battery_detail = Gtk.Label(xalign=0)
        self.battery_detail.add_css_class("dim")
        text = Gtk.Box(orientation=Gtk.Orientation.VERTICAL)
        text.append(self.battery_percent)
        text.append(self.battery_detail)
        battery_row.append(self.battery_icon)
        battery_row.append(text)
        box.append(battery_row)

        box.append(section("POWER MODE"))
        profile_row = Gtk.Box(spacing=6, homogeneous=True)
        self.profile_buttons = {}
        group = None
        for name, icon, label in PROFILES:
            button = Gtk.ToggleButton(label=f"{icon}  {label}")
            button.add_css_class("profile")
            if group:
                button.set_group(group)
            group = group or button
            button.connect("toggled", self.on_profile_toggled, name)
            self.profile_buttons[name] = button
            profile_row.append(button)
        box.append(profile_row)

        box.append(section("BRIGHTNESS"))
        brightness_row = Gtk.Box(spacing=10)
        sun = Gtk.Label(label=SUN_ICON)
        self.brightness = Gtk.Scale.new_with_range(Gtk.Orientation.HORIZONTAL, 1, 100, 1)
        self.brightness.set_draw_value(False)
        self.brightness.set_hexpand(True)
        self.brightness.connect("value-changed", self.on_brightness_changed)
        self.brightness_value = Gtk.Label(width_chars=4, xalign=1)
        brightness_row.append(sun)
        brightness_row.append(self.brightness)
        brightness_row.append(self.brightness_value)
        box.append(brightness_row)

        night_row = Gtk.Box(spacing=10)
        night_label = Gtk.Label(label=f"{MOON_ICON}  Night light", xalign=0, hexpand=True)
        self.night_switch = Gtk.Switch(valign=Gtk.Align.CENTER)
        self.night_switch.connect("notify::active", self.on_night_light_toggled)
        night_row.append(night_label)
        night_row.append(self.night_switch)
        box.append(night_row)

        self.connect("notify::is-active", self.on_active_changed)
        self.refresh()
        GLib.timeout_add_seconds(REFRESH_SECONDS, self.refresh)

    def refresh(self):
        self.updating = True

        capacity, status, time_left = read_battery()
        if capacity is None:
            self.battery_percent.set_label(status)
        else:
            self.battery_icon.set_label(battery_icon(capacity, status))
            self.battery_percent.set_label(f"{capacity}%")
            detail = status if not time_left else f"{status} · {time_left}"
            self.battery_detail.set_label(detail)

        profile = run("powerprofilesctl", "get")
        if profile in self.profile_buttons:
            self.profile_buttons[profile].set_active(True)

        brightness = read_brightness()
        if brightness is not None and self.brightness_timer is None:
            self.brightness.set_value(brightness)
            self.brightness_value.set_label(f"{brightness}%")

        self.night_switch.set_active(night_light_on())

        self.updating = False
        return GLib.SOURCE_CONTINUE

    def on_profile_toggled(self, button, name):
        if self.updating or not button.get_active():
            return
        subprocess.Popen(["powerprofilesctl", "set", name])

    def on_brightness_changed(self, scale):
        value = int(scale.get_value())
        self.brightness_value.set_label(f"{value}%")
        if self.updating:
            return
        if self.brightness_timer is not None:
            GLib.source_remove(self.brightness_timer)
        self.brightness_timer = GLib.timeout_add(80, self.apply_brightness, value)

    def apply_brightness(self, value):
        subprocess.Popen(["brightnessctl", "-q", "set", f"{value}%"])
        self.brightness_timer = None
        return GLib.SOURCE_REMOVE

    def on_night_light_toggled(self, switch, _param):
        if self.updating:
            return
        if switch.get_active():
            try:
                subprocess.Popen(
                    ["hyprsunset", "-t", NIGHT_LIGHT_TEMPERATURE],
                    stdout=subprocess.DEVNULL,
                    stderr=subprocess.DEVNULL,
                    start_new_session=True,
                )
            except FileNotFoundError:
                subprocess.Popen(["notify-send", "Night light", "hyprsunset is not installed"])
                self.updating = True
                switch.set_active(False)
                self.updating = False
        else:
            subprocess.run(["pkill", "-x", "hyprsunset"], check=False)

    def on_active_changed(self, window, _param):
        if self.is_active():
            self.was_active = True
        elif self.was_active:
            self.get_application().quit()


def on_activate(app):
    provider = Gtk.CssProvider()
    provider.load_from_string(CSS)
    Gtk.StyleContext.add_provider_for_display(
        Gdk.Display.get_default(), provider, Gtk.STYLE_PROVIDER_PRIORITY_APPLICATION
    )
    PowerPanel(app).present()


def main():
    app = Gtk.Application(application_id="local.PowerPanel")
    app.connect("activate", on_activate)
    app.run(None)


if __name__ == "__main__":
    main()
