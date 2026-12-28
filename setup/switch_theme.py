#!/usr/bin/env python3
import os
import re
import shutil
import signal
import sys

from common import HOME, ON_MACOS, capture, fail, find_command, report_results, run
from links import config_links, repoint
from recolor import active_theme, remove_copies_except, theme_names, write_copies, write_current


def apply_theme(name):
    links = config_links(True)
    copied = write_copies(name, [source for _, source, _ in links])
    for _, source, target in links:
        repoint(source, target, source in copied)
    remove_copies_except(copied)
    write_current(name)


def refresh_theme():
    name = active_theme()
    try:
        apply_theme(name)
    except ValueError as error:
        fail(error)


def signal_app(name, number):
    for line in capture("ps", "-U", os.getuid(), "-o", "pid=,comm=").splitlines():
        pid, _, command = line.strip().partition(" ")
        if os.path.basename(command.strip()) == name:
            try:
                os.kill(int(pid), number)
            except ProcessLookupError:
                pass


def ghostty_can_reload():
    ghostty = shutil.which("ghostty") or "/Applications/Ghostty.app/Contents/MacOS/ghostty"
    if not os.path.exists(ghostty):
        return False
    version = re.search(r"(\d+)\.(\d+)", capture(ghostty, "+version"))
    return bool(version) and (int(version[1]), int(version[2])) >= (1, 2)


def reload_apps():
    signal_app("kitty", signal.SIGUSR1)
    if ghostty_can_reload():
        signal_app("ghostty", signal.SIGUSR2)
    if find_command("tmux"):
        run("tmux", "source-file", HOME / ".tmux.conf", quiet=True)
    if ON_MACOS:
        return
    cache = os.environ.get("XDG_CACHE_HOME") or HOME / ".cache"
    try:
        os.unlink(os.path.join(cache, "starship-embedded.toml"))
    except FileNotFoundError:
        pass
    if os.environ.get("HYPRLAND_INSTANCE_SIGNATURE"):
        run("hyprctl", "reload", quiet=True)
        run("makoctl", "reload", quiet=True)
    if find_command("kwriteconfig6"):
        from theme import color_kde_apps

        color_kde_apps()


def list_themes(file=sys.stdout):
    active = active_theme()
    for name in theme_names():
        print(f"{'*' if name == active else ' '} {name}", file=file)


def main(arguments):
    if not arguments:
        return list_themes()
    if len(arguments) > 1 or arguments[0].startswith("-"):
        sys.exit("Usage: theme [NAME]")
    name = arguments[0]
    if name not in theme_names():
        print(f"Unknown theme: {name}", file=sys.stderr)
        list_themes(sys.stderr)
        sys.exit(1)
    try:
        apply_theme(name)
    except ValueError as error:
        sys.exit(str(error))
    reload_apps()
    print(f"Theme: {name}. Reopen apps that still show the old colours.")
    report_results()


if __name__ == "__main__":
    try:
        main(sys.argv[1:])
    except KeyboardInterrupt:
        sys.exit(130)
