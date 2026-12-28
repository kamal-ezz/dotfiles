import os
import pwd
import re
import shutil
import subprocess
from pathlib import Path

from common import (
    CONFIG,
    DATA,
    HOME,
    capture,
    command_available,
    fail,
    read_text,
    record_failure,
    run,
    write_text,
)

MPV_ENTRY = Path("/usr/share/applications/mpv.desktop")


def login_shell():
    if not command_available("fish", "the login shell"):
        return
    fish = shutil.which("fish", path=f"/usr/bin{os.pathsep}{os.environ['PATH']}")
    user = pwd.getpwuid(os.getuid())
    shells = read_text("/etc/shells").splitlines()
    if user.pw_shell.endswith("/fish") and user.pw_shell in shells:
        return
    if fish not in shells:
        fail(f"Login shell not changed: {fish} is not in /etc/shells")
    elif run("sudo", "usermod", "--shell", fish, user.pw_name):
        print("fish is the login shell from the next login")
    else:
        record_failure()


def default_browser():
    if not command_available("helium-browser", "the default browser"):
        return
    if capture("xdg-settings", "get", "default-web-browser", stderr=subprocess.DEVNULL) == "helium.desktop":
        return
    if run("xdg-settings", "set", "default-web-browser", "helium.desktop") and run(
        "xdg-mime", "default", "helium.desktop", "application/xhtml+xml"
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
    if types and run("xdg-mime", "default", "mpv.desktop", *types):
        print("mpv is the default player")
    else:
        record_failure()


def default_pdf_reader():
    if command_available("okular", "the PDF reader") and not run(
        "xdg-mime", "default", "okularApplication_pdf.desktop", "application/pdf"
    ):
        record_failure()


def vscode_password_store():
    settings = HOME / ".vscode/argv.json"
    entry = '\t"password-store": "kwallet6"'
    if not command_available("code", "VS Code's password store"):
        return
    text = read_text(settings)
    if '"password-store"' in text:
        return
    if not settings.exists():
        write_text(settings, f"{{\n{entry}\n}}\n")
    else:
        text, added = re.subn(r"^\{[^\S\n]*$", lambda _: f"{{\n{entry},", text, count=1, flags=re.M)
        if not added:
            fail(f"Could not add {entry.strip()} to {settings}")
            return
        write_text(settings, text)
    print("VS Code keeps its passwords in KWallet")
