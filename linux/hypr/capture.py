#!/usr/bin/python3
import fcntl
import os
import shutil
import sys
import time
from datetime import datetime
from pathlib import Path

from desktop import RUNTIME, read, run
from screenshot import select_area

UNIT = "moonlight-recording.service"
DIRECTORY = Path.home() / "Videos/Recordings"


def recording():
    return run("systemctl", "--user", "is-active", "--quiet", UNIT)


def start():
    geometry = select_area()
    if not geometry:
        sys.exit(0)
    os.umask(0o077)
    DIRECTORY.mkdir(parents=True, exist_ok=True)
    file = DIRECTORY / f"{datetime.now():%Y-%m-%d_%H-%M-%S-%f}.mkv"
    started = run(
        "systemd-run",
        "--user",
        "--quiet",
        "--collect",
        f"--unit={UNIT}",
        "--property=KillSignal=SIGINT",
        "--property=UMask=0077",
        "--property=PartOf=graphical-session.target",
        f"--setenv=WAYLAND_DISPLAY={os.environ['WAYLAND_DISPLAY']}",
        shutil.which("wf-recorder") or "wf-recorder",
        "-g",
        geometry,
        "-f",
        str(file),
    )
    time.sleep(0.4)
    if not started or not recording():
        run("notify-send", "-u", "critical", "Recording failed", "Check the wf-recorder output in the user journal")


def toggle():
    with open(f"{RUNTIME}/moonlight-recording.lock", "w") as lock:
        try:
            fcntl.flock(lock, fcntl.LOCK_EX | fcntl.LOCK_NB)
        except BlockingIOError:
            return
        if recording():
            run("systemctl", "--user", "stop", UNIT)
            run("notify-send", "Recording stopped", "Check ~/Videos/Recordings")
        else:
            start()
        run("qs", "ipc", "call", "desktop", "refresh", "recording")


def main():
    os.environ["PATH"] += f":{Path.home()}/.local/lib/dotfiles"
    match sys.argv[1:]:
        case ["color", *_]:
            os.execvp("hyprpicker", ["hyprpicker", "--autocopy", "--notify"])
        case ["status", *_]:
            print(read("systemctl", "--user", "is-active", UNIT))
        case ["record", *_]:
            toggle()
        case _:
            sys.exit(2)


if __name__ == "__main__":
    main()
