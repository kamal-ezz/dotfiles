#!/usr/bin/python3
import os
import shutil
import sys

from desktop import run, usage
from keepawake import allow_sleep


def log_out():
    if shutil.which("hyprshutdown"):
        os.execvp("hyprshutdown", ["hyprshutdown"])
    # UWSM has to stop the services before Hyprland exits, or they fail.
    if run("uwsm", "check", "is-active"):
        os.execvp("uwsm", ["uwsm", "stop"])
    os.execvp("hyprctl", ["hyprctl", "dispatch", "hl.dsp.exit()"])


def main():
    match sys.argv[1:]:
        case ["logout", *_]:
            log_out()
        case ["suspend", *_]:
            allow_sleep()
            os.execvp("systemctl", ["systemctl", "suspend"])
        case _:
            usage("logout|suspend")


if __name__ == "__main__":
    main()
