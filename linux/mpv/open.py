#!/usr/bin/env python3
import fcntl
import json
import os
import re
import socket
import subprocess
import sys
import time

runtime = os.environ.get("XDG_RUNTIME_DIR") or f"/tmp/mpv-{os.getuid()}"
address = os.path.join(runtime, "mpv-window.sock")


def connect():
    client = socket.socket(socket.AF_UNIX)
    client.settimeout(3)
    try:
        client.connect(address)
    except OSError:
        client.close()
        return None
    return client


def request(stream, *command):
    stream.write(json.dumps({"command": command, "request_id": 1}).encode() + b"\n")
    stream.flush()
    for line in stream:
        reply = json.loads(line)
        if reply.get("request_id") == 1 and "error" in reply:
            return reply.get("data") if reply["error"] == "success" else None
    raise ConnectionError


def focus(pid):
    if not os.environ.get("HYPRLAND_INSTANCE_SIGNATURE"):
        return
    try:
        subprocess.run(
            ["hyprctl", "dispatch", f'hl.dsp.focus({{ window = "pid:{pid}" }})'],
            stdout=subprocess.DEVNULL,
            stderr=subprocess.DEVNULL,
            timeout=3,
        )
    except (OSError, subprocess.TimeoutExpired):
        pass


def reuse(files):
    client = connect()
    if not client:
        return False
    try:
        with client, client.makefile("rwb") as stream:
            pid = request(stream, "get_property", "pid")
            if not pid:
                return False
            if files:
                first = request(stream, "get_property", "playlist-count") or 0
                for file in files:
                    request(stream, "loadfile", file, "append")
                request(stream, "playlist-play-index", first)
                request(stream, "set_property", "pause", False)
    except (OSError, ValueError):
        return False
    focus(pid)
    return True


def absolute(file):
    return file if re.match(r"[A-Za-z][\w+.-]*://", file) else os.path.abspath(file)


files = [absolute(file) for file in sys.argv[1:]]
os.makedirs(runtime, mode=0o700, exist_ok=True)
lock = open(os.path.join(runtime, "mpv-window.lock"), "w")
fcntl.flock(lock, fcntl.LOCK_EX)
if reuse(files):
    sys.exit()

if os.fork() == 0:
    deadline = time.monotonic() + 5
    while time.monotonic() < deadline:
        client = connect()
        if client:
            client.close()
            break
        time.sleep(0.05)
    os._exit(0)

os.execvp(
    "mpv",
    [
        "mpv",
        "--player-operation-mode=pseudo-gui",
        "--terminal=yes",
        "--really-quiet",
        f"--input-ipc-server={address}",
        "--",
        *files,
    ],
)
