#!/usr/bin/python3
import fcntl
import os
from pathlib import Path

from desktop import RUNTIME, call

UNLOCKED = 42


def main():
    lock = open(f"{RUNTIME}/lock-screen.lock", "w")
    try:
        fcntl.flock(lock, fcntl.LOCK_EX | fcntl.LOCK_NB)
    except BlockingIOError:
        return
    screen = Path.home() / ".config/quickshell/lock"
    if call("qs", "-p", str(screen), env={**os.environ, "QS_DISABLE_CRASH_HANDLER": "1"}).returncode == UNLOCKED:
        return
    os.set_inheritable(lock.fileno(), True)
    os.execvp("hyprlock", ["hyprlock", "--no-fade-in"])


if __name__ == "__main__":
    main()
