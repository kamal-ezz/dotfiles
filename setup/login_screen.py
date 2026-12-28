import grp
import os
import pwd
import re
from pathlib import Path

from common import (
    REPO,
    WALLPAPER,
    Results,
    capture,
    command_available,
    install_root,
    record_failure,
    run,
)
from distros import FAMILY
from services import is_enabled

GREETD = Path("/etc/greetd")
GREETER_WALLPAPER = Path("/var/lib/greeter-wallpaper")

GREETD_FILES = [
    ("sway.conf", GREETD / "sway.conf"),
    ("hidden-session.desktop", GREETD / "data/wayland-sessions/sway.desktop"),
    ("regreet.toml", GREETD / "regreet.toml"),
    ("regreet.css", GREETD / "regreet.css"),
    ("hidden-session.desktop", GREETD / "data/wayland-sessions/hyprland.desktop"),
    ("pam", Path("/etc/pam.d/greetd")),
]


def owned(path):
    return path.exists() and path.stat().st_uid == os.geteuid()


def greeter_background():
    if not WALLPAPER.exists():
        return True
    if not command_available("magick", "the login screen's background"):
        return False
    if not owned(GREETER_WALLPAPER):
        user = pwd.getpwuid(os.geteuid()).pw_name
        group = grp.getgrgid(os.getegid()).gr_name
        if not run("sudo", "install", "-d", "-m755", "-o", user, "-g", group, GREETER_WALLPAPER):
            record_failure()
            return False
    if not run(REPO / "linux/greetd/background.sh"):
        record_failure()
        return False
    return True


def login_screen():
    if FAMILY != "arch":
        print("Keeping the current login screen: the one here only works on Arch")
        return
    before = Results.failures
    if not all(command_available(command, "the login screen") for command in ("greetd", "sway", "regreet")):
        return
    if not greeter_background():
        return
    for source, target in GREETD_FILES:
        install_root(REPO / "linux/greetd" / source, target)
    if Results.failures == before:
        install_root(REPO / "linux/greetd/config.toml", GREETD / "config.toml")
    if Results.failures != before or is_enabled("greetd.service"):
        return
    if not run("sudo", "systemctl", "enable", "--force", "greetd.service"):
        record_failure()
        return
    print("greetd is the login screen from the next boot. If it doesn't come up:")
    print("  press Ctrl+Alt+F3 and log in; uwsm start hyprland-uwsm.desktop starts Hyprland,")
    print("  and journalctl -b -u greetd and (as root) /var/log/regreet/log say why.")


def remove_sddm():
    if FAMILY != "arch" or Results.failures or not run("pacman", "-Q", "sddm", quiet=True):
        return
    if not is_enabled("greetd.service") or not run("systemctl", "is-active", "--quiet", "greetd.service"):
        print("SDDM is still installed: reboot into greetd, then run setup again to remove it")
        return
    info = capture("pacman", "-Qi", "sddm", env={**os.environ, "LC_ALL": "C"})
    required = re.search(r"^Required By *: *(.*)$", info, flags=re.M)
    if not required or required[1] != "None":
        print(f"Keeping SDDM (disabled): needed by {required[1] if required else 'unknown packages'}")
    elif not run("sudo", "pacman", "-Rns", "sddm"):
        record_failure()


def enable_plasma_login():
    if is_enabled("plasmalogin.service"):
        return
    if not run("systemctl", "cat", "plasmalogin.service", quiet=True):
        print("Keeping the current login screen: Plasma Login Manager is not installed")
        return
    if run("sudo", "systemctl", "enable", "--force", "plasmalogin.service"):
        print("Plasma Login Manager will start on the next boot.")
    else:
        record_failure()
