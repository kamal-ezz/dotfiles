import os
import re
import shutil
import subprocess
from pathlib import Path

from common import (
    CONFIG,
    DATA,
    capture,
    command_available,
    read_text,
    record_failure,
    run,
    write_text,
)

MPV_ENTRY = Path("/usr/share/applications/mpv.desktop")


def set_default(entry, *types):
    path = f"{os.environ['PATH']}{os.pathsep}/usr/lib64/qt6/bin"
    return run("xdg-mime", "default", entry, *types, env={**os.environ, "PATH": path})


def default_terminal():
    if not command_available("ghostty", "the default terminal"):
        return
    general = ("kwriteconfig6", "--file", CONFIG / "kdeglobals", "--group", "General", "--key")
    if not (
        run(*general, "TerminalApplication", "--", f"{shutil.which('ghostty')} --gtk-single-instance=false")
        and run(*general, "TerminalService", "--delete")
    ):
        record_failure()


def default_browser():
    if not command_available("helium", "the default browser"):
        return
    if capture("xdg-settings", "get", "default-web-browser", stderr=subprocess.DEVNULL) == "helium.desktop":
        return
    if run("xdg-settings", "set", "default-web-browser", "helium.desktop") and set_default(
        "helium.desktop", "application/xhtml+xml"
    ):
        print("Helium is the default browser")
    else:
        record_failure()


def mpv_single_window(entry):
    target = DATA / "applications/mpv.desktop"
    command = f'Exec=python3 "{CONFIG}/mpv/open.py" %U'
    content = re.sub(r"^Exec=.*$", lambda _: command, entry, flags=re.M)
    if read_text(target) != content:
        write_text(target, content)
        print("mpv opens files in one window")


def default_player():
    if not command_available("mpv", "the default player"):
        return
    entry = MPV_ENTRY.read_text(encoding="utf-8")
    mpv_single_window(entry)
    if capture("xdg-mime", "query", "default", "video/mp4", stderr=subprocess.DEVNULL) == "mpv.desktop":
        return
    types = [
        kind
        for line in re.findall(r"^MimeType=(.*)$", entry, flags=re.M)
        for kind in line.split(";")
        if kind.startswith(("audio/", "video/"))
    ]
    if types and set_default("mpv.desktop", *types):
        print("mpv is the default player")
    else:
        record_failure()


def default_pdf_reader():
    if command_available("okular", "the PDF reader") and not set_default(
        "okularApplication_pdf.desktop", "application/pdf"
    ):
        record_failure()
