#!/usr/bin/python3
import os
import sys

from desktop import osd, refresh, run, usage

UNIT = "keep-awake"


def active():
    return run("systemctl", "--user", "is-active", "--quiet", UNIT)


def block_sleep():
    inhibit = ["systemd-inhibit", "--what=sleep", "--who=Keep awake", "--why=Blocked from the bar"]
    run("systemd-run", "--user", "--quiet", "--collect", f"--unit={UNIT}", *inhibit, "sleep", "infinity")


def allow_sleep():
    if not active():
        return False
    run("systemctl", "--user", "stop", UNIT)
    refresh("keepawake")
    return True


def toggle():
    if allow_sleep():
        osd("󰾪  Automatic sleep allowed")
    else:
        block_sleep()
        refresh("keepawake")
        osd("󰅶  Automatic sleep blocked · Screen still locks")


def main():
    match sys.argv[1:]:
        case ["toggle", *_]:
            toggle()
        case ["off", *_]:
            sys.exit(0 if allow_sleep() else 1)
        case ["active", *_]:
            sys.exit(0 if active() else 1)
        case ["idle-suspend", *_]:
            if not active():
                os.execvp("systemctl", ["systemctl", "suspend"])
        case ["status", *_]:
            print("on" if active() else "off")
        case _:
            usage("toggle|off|active|idle-suspend|status")


if __name__ == "__main__":
    main()
