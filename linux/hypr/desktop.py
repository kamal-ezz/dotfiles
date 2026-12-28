import json
import os
import subprocess
import sys
from pathlib import Path

SILENT = bool(os.environ.get("NO_OSD"))
RUNTIME = os.environ.get("XDG_RUNTIME_DIR") or f"/run/user/{os.getuid()}"


def color(name, default):
    try:
        return json.loads((Path.home() / ".config/dotfiles/theme.json").read_text())[name]
    except (OSError, ValueError, KeyError):
        return default


def call(*command, **options):
    try:
        return subprocess.run(command, text=True, **options)
    except OSError as error:
        print(f"{command[0]}: {error.strerror}", file=sys.stderr)
        return subprocess.CompletedProcess(command, 127, "")


def run(*command, quiet=False):
    output = subprocess.DEVNULL if quiet else None
    return call(*command, stdout=output, stderr=output).returncode == 0


def read(*command, quiet=False):
    return call(*command, stdout=subprocess.PIPE, stderr=subprocess.DEVNULL if quiet else None).stdout.strip()


def refresh(topic):
    run("qs", "ipc", "call", "desktop", "refresh", topic, quiet=True)


def osd(text, value=None, category=None):
    if SILENT:
        return
    options = ["--app-name=osd", "--urgency=low", "--hint=string:x-canonical-private-synchronous:osd"]
    if value is not None:
        options.append(f"--hint=int:value:{value}")
    if category:
        options.append(f"--category={category}")
    run("notify-send", *options, text)


def usage(commands):
    print(f"Usage: {sys.argv[0]} {commands}", file=sys.stderr)
    sys.exit(2)
