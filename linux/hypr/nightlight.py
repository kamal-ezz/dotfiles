#!/usr/bin/python3
import json
import os
import re
import sys
from pathlib import Path

from desktop import osd, read, refresh, run, usage

STEP = 30
WARMEST = 2500
NEUTRAL = 6000
DEFAULT_NIGHT = 4000
CONFIG = Path(os.environ.get("XDG_CONFIG_HOME") or Path.home() / ".config") / "hypr/hyprsunset.conf"


def sunset(*arguments):
    return read("hyprctl", "hyprsunset", *arguments, quiet=True)


def current():
    temperature = sunset("temperature")
    return int(temperature) if temperature.isdecimal() else None


def shift(temperature, mired):
    kelvin = 1000000 // (1000000 // temperature + mired)
    return (kelvin + 50) // 100 * 100


def night_temperature():
    text = CONFIG.read_text() if CONFIG.exists() else ""
    temperatures = [int(value) for value in re.findall(r"^\s*temperature\s*=\s*(\d+)\s*$", text, flags=re.M)]
    coolest = min(temperatures, default=DEFAULT_NIGHT)
    return coolest if coolest < NEUTRAL else DEFAULT_NIGHT


def scheduled():
    profile = sunset("profile")
    temperature = re.search(r"^Temperature:\s*(\d+)", profile, flags=re.M)
    identity = re.search(r"^Identity:\s*true", profile, flags=re.M)
    return int(temperature[1]) if temperature and not identity else NEUTRAL


def show(temperature):
    osd(f"󰖔  Night light  {'Off' if temperature >= NEUTRAL else f'{temperature} K'}")


def set_temperature(temperature):
    if temperature >= NEUTRAL:
        applied = sunset("temperature", str(NEUTRAL)) == "ok" and sunset("identity") == "ok"
    else:
        temperature = max(temperature, WARMEST)
        applied = sunset("temperature", str(temperature)) == "ok"
    if not applied:
        run("notify-send", "--app-name=Night light", "Night light", "hyprsunset is not running")
        sys.exit(1)
    refresh("display")
    show(temperature)


def summary():
    temperature = current()
    available = temperature is not None
    manual = False
    if available:
        wanted = scheduled()
        manual = temperature != wanted and min(temperature, wanted) < NEUTRAL
    else:
        temperature = NEUTRAL
    return {
        "on": temperature < NEUTRAL,
        "kelvin": temperature,
        "available": available,
        "manual": manual,
        "warmest": WARMEST,
        "neutral": NEUTRAL,
    }


def main():
    match sys.argv[1:]:
        case ["toggle", *_]:
            on = (current() or NEUTRAL) < NEUTRAL
            set_temperature(NEUTRAL if on else night_temperature())
        case ["warmer", *_]:
            set_temperature(shift(min(current() or NEUTRAL, NEUTRAL), STEP))
        case ["cooler", *_]:
            set_temperature(shift(min(current() or NEUTRAL, NEUTRAL), -STEP))
        case ["set", kelvin, *_] if kelvin.isdecimal():
            set_temperature(int(kelvin))
        case ["auto", *_]:
            if sunset("reset") != "ok":
                sys.exit(1)
            refresh("display")
            show(current() or NEUTRAL)
        case ["summary", *_]:
            print(json.dumps(summary()))
        case _:
            usage(f"toggle|warmer|cooler|set <kelvin, {NEUTRAL} or more turns it off>|auto|summary")


if __name__ == "__main__":
    main()
