import hashlib
import subprocess
from pathlib import Path

from common import (
    CONFIG,
    REPO,
    WALLPAPER,
    capture,
    command_available,
    execute,
    record_failure,
    run,
)
from links import link_config

GTK_SETTINGS = {
    "color-scheme": "prefer-dark",
    "gtk-theme": "adw-gtk3-dark",
    "icon-theme": "Papirus-Dark",
    "cursor-theme": "breeze_cursors",
    "cursor-size": "24",
}


def install_wallpaper():
    result = execute(["xdg-user-dir", "PICTURES"], stdout=subprocess.PIPE)
    if result.returncode != 0:
        record_failure()
        return
    image = Path(result.stdout.rstrip("\n")) / "Wallpapers/851.jpg"
    if not image.exists():
        image.parent.mkdir(parents=True, exist_ok=True)
        if not run("cp", "-nT", "--", REPO / "linux/wallpapers/851.jpg", image):
            record_failure()
            return
    if not WALLPAPER.exists():
        link_config("hyprpaper", image, WALLPAPER)


def set_kde(group, key, value):
    return run("kwriteconfig6", "--file", CONFIG / "kdeglobals", "--group", group, "--key", key, "--", value)


def apply_scheme(scheme):
    group = ""
    for line in scheme.splitlines():
        key, separator, value = line.partition("=")
        if line.startswith("[") and line.endswith("]"):
            group = line[1:-1]
        elif separator and not set_kde(group, key, value):
            return False
    return True


def theme_kde_apps():
    if not command_available("kwriteconfig6", "the KDE apps' theme"):
        return
    file = CONFIG / "kdeglobals"
    scheme = (REPO / "linux/dolphin/NebulaDrift.colors").read_bytes()
    digest = hashlib.sha1(scheme).hexdigest()
    if capture("kreadconfig6", "--file", file, "--group", "General", "--key", "ColorSchemeHash") != digest:
        if not apply_scheme(scheme.decode()):
            record_failure()
            return
        if set_kde("General", "ColorSchemeHash", digest):
            print("KDE apps use Nebula Drift")

    if not (
        set_kde("Icons", "Theme", "Papirus-Dark")
        and set_kde("UiSettings", "ColorScheme", "NebulaDrift")
        and set_kde("KDE", "widgetStyle", "Breeze")
        and set_kde("General", "TerminalApplication", "ghostty --gtk-single-instance=false")
        and run("kwriteconfig6", "--file", file, "--group", "General", "--key", "TerminalService", "--delete")
    ):
        record_failure()


def theme_gtk_apps():
    if not command_available("gsettings", "the GTK apps' theme"):
        return
    for key, value in GTK_SETTINGS.items():
        if not run("gsettings", "set", "org.gnome.desktop.interface", key, value):
            record_failure()
