#!/usr/bin/python3
import sys

from desktop import SILENT, osd, read, refresh, run, usage

CURVE = 1.5


def read_light():
    fields = read("brightnessctl", "-c", "backlight", "-m").split("\n")[0].split(",")
    if len(fields) < 5:
        sys.exit(1)
    return int(fields[2]), int(fields[4])


def percent():
    current, maximum = read_light()
    return int(100 * (current / maximum) ** (1 / CURVE) + 0.5)


def change(amount):
    run("brightnessctl", "-c", "backlight", "-q", f"-e{CURVE}", "-n2", "set", amount)
    refresh("display")
    if not SILENT:
        level = percent()
        osd(f"󰃠  Brightness  {level}%", value=level)


def dim():
    current, maximum = read_light()
    target = max(1, min(maximum // 10, current // 2))
    run("brightnessctl", "-c", "backlight", "-q", "-s", "set", str(target))
    refresh("display")


def main():
    match sys.argv[1:]:
        case ["get", *_]:
            print(percent())
        case ["set", level, *_]:
            change(f"{level}%")
        case ["up", *rest]:
            change(f"{rest[0] if rest else 5}%+")
        case ["down", *rest]:
            change(f"{rest[0] if rest else 5}%-")
        case ["dim", *_]:
            dim()
        case ["restore", *_]:
            run("brightnessctl", "-c", "backlight", "-q", "-r", quiet=True)
            refresh("display")
        case _:
            usage("get|set <percent>|up|down [step]|dim|restore")


if __name__ == "__main__":
    main()
