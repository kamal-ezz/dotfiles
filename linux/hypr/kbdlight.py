#!/usr/bin/python3
import json
import sys
from pathlib import Path

from desktop import osd, run, usage

NAMES = {
    1: ["Off", "On"],
    2: ["Off", "Low", "High"],
    3: ["Off", "Low", "Medium", "High"],
}


def find_light():
    for light in sorted(Path("/sys/class/leds").glob("*::kbd_backlight")):
        return light
    print(f"{sys.argv[0]}: no keyboard backlight", file=sys.stderr)
    sys.exit(1)


def describe(level, maximum):
    if maximum in NAMES:
        return NAMES[maximum][level]
    return f"{100 * level // maximum}%" if level else "Off"


def set_level(light, level, maximum):
    level = min(max(level, 0), maximum)
    if not run("brightnessctl", "-q", "-d", light.name, "set", str(level)):
        sys.exit(1)
    icon = "󰌌" if level else "󰌐"
    osd(f"{icon}  Keyboard light  {describe(level, maximum)}", value=100 * level // maximum)


def main():
    light = find_light()
    level = int((light / "brightness").read_text())
    maximum = int((light / "max_brightness").read_text())
    match sys.argv[1:]:
        case ["get", *_]:
            print(json.dumps({"level": level, "max": maximum, "names": NAMES.get(maximum, [])}))
        case ["set", wanted, *_] if wanted.isdecimal():
            set_level(light, int(wanted), maximum)
        case ["up", *_]:
            set_level(light, level + 1, maximum)
        case ["down", *_]:
            set_level(light, level - 1, maximum)
        case ["cycle", *_]:
            set_level(light, (level + 1) % (maximum + 1), maximum)
        case _:
            usage(f"get|set <0 to {maximum}>|up|down|cycle")


if __name__ == "__main__":
    main()
