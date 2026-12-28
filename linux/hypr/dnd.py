#!/usr/bin/python3
import sys

from desktop import SILENT, osd, read, refresh, run, usage

QUIET = "do-not-disturb"
FULLSCREEN = "fullscreen-dnd"


def modes():
    return read("makoctl", "mode").splitlines()


def change(*arguments):
    if not run("makoctl", "mode", *arguments, quiet=True):
        sys.exit(1)
    refresh("dnd")


def main():
    match sys.argv[1:]:
        case ["fullscreen-on", *_]:
            if QUIET not in modes():
                change("-a", QUIET, "-a", FULLSCREEN)
        case ["fullscreen-off", *_]:
            if FULLSCREEN in modes():
                change("-r", QUIET, "-r", FULLSCREEN)
        case ["toggle", *_]:
            change("-r", FULLSCREEN, "-t", QUIET)
            if not SILENT:
                osd("󰂛  Do not disturb on" if QUIET in modes() else "󰂚  Notifications on")
        case ["active", *_]:
            sys.exit(0 if QUIET in modes() else 1)
        case _:
            usage("toggle|active|fullscreen-on|fullscreen-off")


if __name__ == "__main__":
    main()
