#!/usr/bin/python3
import fcntl
import json
import sys
from pathlib import Path

from desktop import RUNTIME, color, osd, read, run, usage
from keepawake import allow_sleep

LOW = 20
CRITICAL = 10
EMPTY = 5
ICONS = ["", "", "", "", ""]
BOLT = ""
STATE = Path(RUNTIME) / "battery-indicator"

WARNINGS = {
    1: ("Battery low", "normal", "Plug in soon."),
    2: ("Battery critical", "critical", "Plug in now."),
    3: ("Battery almost empty", "critical", "Save your work."),
}


def read_value(path):
    try:
        return path.read_text().strip()
    except OSError:
        return None


def find_power():
    battery, plugged = None, False
    for supply in sorted(Path("/sys/class/power_supply").glob("*")):
        kind = read_value(supply / "type")
        if kind == "Mains":
            plugged = plugged or read_value(supply / "online") == "1"
        elif kind == "Battery" and not battery and read_value(supply / "scope") != "Device":
            capacity, status = read_value(supply / "capacity"), read_value(supply / "status")
            if capacity and status:
                battery = int(capacity), status
    return battery, plugged


def icon(capacity, status):
    step = ICONS[min(capacity * len(ICONS) // 100, len(ICONS) - 1)]
    return f"{BOLT} {step}" if status == "Charging" else step


def warning_level(capacity, plugged):
    if plugged or capacity > LOW:
        return 0
    return 3 if capacity <= EMPTY else 2 if capacity <= CRITICAL else 1


def warn(level, capacity):
    summary, urgency, advice = WARNINGS[level]
    allow_sleep()
    return read(
        "notify-send",
        "--print-id",
        "--app-name=Battery",
        f"--urgency={urgency}",
        "--hint=string:x-canonical-private-synchronous:battery",
        f"{icon(capacity, 'Discharging')}  {summary}",
        f"{capacity}% · {advice}",
    )


def label(capacity, status, plugged):
    if plugged:
        tint = color("green", "#66e6a8")
    elif capacity <= CRITICAL:
        tint = color("red", "#ff5c8d")
    elif capacity <= LOW:
        tint = color("yellow", "#ffcb6b")
    else:
        tint = color("subtext", "#c8c6e8")
    return f'<span foreground="{tint}">{icon(capacity, status)}  {capacity}%</span>'


def load_state(plugged):
    fields = (read_value(STATE) or "").split()
    if len(fields) < 2:
        return plugged, 0, ""
    return fields[0] == "1", int(fields[1]), fields[2] if len(fields) > 2 else ""


def update(capacity, plugged):
    with open(f"{STATE}.lock", "w") as lock:
        fcntl.flock(lock, fcntl.LOCK_EX)
        level = warning_level(capacity, plugged)
        was_plugged, previous_level, warning = load_state(plugged)
        if plugged and not was_plugged:
            if warning:
                run("makoctl", "dismiss", "-n", warning, quiet=True)
            warning = ""
            osd(f"{icon(capacity, 'Charging')}  Plugged in", category="plugged-in")
        elif was_plugged and not plugged and level == 0:
            osd(f"{icon(capacity, 'Discharging')}  On battery", category="on-battery")
        if level > previous_level:
            warning = warn(level, capacity)
        STATE.write_text(f"{int(plugged)} {level} {warning}\n")


def main():
    command = sys.argv[1] if len(sys.argv) > 1 else "update"
    if command == "scale":
        print(json.dumps({"low": LOW, "critical": CRITICAL, "bolt": BOLT, "icons": ICONS}, ensure_ascii=False))
        return
    battery, plugged = find_power()
    if not battery:
        return
    capacity, status = battery
    if command == "label":
        print(label(capacity, status, plugged))
    elif command == "update":
        update(capacity, plugged)
    else:
        usage("[update|label|scale]")


if __name__ == "__main__":
    main()
