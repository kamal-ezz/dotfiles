from common import CONFIG, command_available, find_command, read_text, record_failure, run, write_text

SESSION_TARGET = "wayland-session-xdg-autostart@hyprland.desktop.target"

SYSTEM_UNITS = ["NetworkManager.service", "bluetooth.service", "power-profiles-daemon.service"]

SESSION_UNITS = [
    ("qs", "moonlight-shell.service"),
    ("pacman", "moonlight-advisories.timer"),
    ("hyprpaper", "hyprpaper.service"),
    ("hypridle", "hypridle.service"),
    ("hyprsunset", "hyprsunset.service"),
    ("mako", "mako.service"),
    ("fumon", "fumon.service"),
    ("polkit-kde-authentication-agent-1", "polkit-agent.service"),
    ("cliphist", "cliphist.service"),
    ("fuzzel", "unlock-drive.service"),
    ("mako", "notification-log.service"),
    ("mako", "usb-notify.service"),
    ("pam_kwallet_init", "kwallet-pam.service"),
]

HELPERS = [
    ("polkit-kde-authentication-agent-1", "polkit-agent.service"),
    ("pam_kwallet_init", "kwallet-pam.service"),
]


def is_enabled(unit):
    return run("systemctl", "is-enabled", "--quiet", unit)


def enable_system_services():
    if not command_available("systemctl", "the system services"):
        return
    for unit in SYSTEM_UNITS:
        if not run("systemctl", "cat", unit, quiet=True) or is_enabled(unit):
            continue
        if run("sudo", "systemctl", "enable", "--now", unit):
            print(f"Enabled {unit}")
        else:
            record_failure()


def locate_helpers():
    for helper, unit in HELPERS:
        path = find_command(helper)
        if not path or path == f"/usr/lib/{helper}":
            continue
        override = CONFIG / f"systemd/user/{unit}.d/path.conf"
        content = f"[Service]\nExecStart=\nExecStart={path}\n"
        if read_text(override) != content:
            write_text(override, content)
            print(f"{unit} runs {path}")


def enable_session_services():
    if not command_available("uwsm", "Hyprland session services"):
        return
    locate_helpers()
    if not run("systemctl", "--user", "daemon-reload"):
        record_failure()
    wants = CONFIG / f"systemd/user/{SESSION_TARGET}.wants"
    for command, unit in SESSION_UNITS:
        if not command_available(command, unit) or (wants / unit).exists():
            continue
        if run("systemctl", "--user", "--quiet", "add-wants", SESSION_TARGET, unit):
            print(f"Enabled {unit} (starts with the next Hyprland session)")
        else:
            record_failure()
