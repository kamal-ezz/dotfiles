import hashlib
import os
import tempfile
from pathlib import Path

from common import (
    CONFIG,
    ON_MACOS,
    command_available,
    fail,
    has_content,
    read_text,
    run,
    warn,
)

UOSC_VERSION = "5.13.0"
UOSC_SHA256 = "4be9da3289285300fa374496c3f1bfd7bb20ac08e890d25bd5a06b28eebe4882"
UOSC_URL = f"https://github.com/tomasklaen/uosc/releases/download/{UOSC_VERSION}/uosc.zip"
THUMBFAST_COMMIT = "3b02f84d6f1fd2fd94110357e06b989883420a8c"
THUMBFAST_URL = f"https://raw.githubusercontent.com/po5/thumbfast/{THUMBFAST_COMMIT}/thumbfast.lua"

ALL_BUTTONS = "self.buttons = options.top_bar_controls == 'left' and {close, max, min} or {min, max, close}"
CLOSE_BUTTON = "self.buttons = {close}"

MPV = CONFIG / "mpv"
SCRIPTS = MPV / "scripts"


def configure_buttons(uosc):
    if ON_MACOS:
        return True
    path = uosc / "elements/TopBar.lua"
    bar = read_text(path)
    if CLOSE_BUTTON in bar:
        return True
    if ALL_BUTTONS not in bar:
        return False
    path.write_text(bar.replace(ALL_BUTTONS, CLOSE_BUTTON), encoding="utf-8")
    return True


def replace_directory(new, target, aside):
    if os.path.lexists(target):
        target.rename(aside)
    try:
        new.rename(target)
    except BaseException:
        if os.path.lexists(aside):
            aside.rename(target)
        raise


def checksum_matches(path):
    if hashlib.sha256(path.read_bytes()).hexdigest() == UOSC_SHA256:
        return True
    warn(f"{path}: checksum mismatch")
    return False


def install_uosc(temp):
    archive = temp / "uosc.zip"
    uosc = temp / "scripts/uosc"
    if not (
        run("curl", "-fsSL", "-o", archive, UOSC_URL)
        and checksum_matches(archive)
        and run("unzip", "-q", archive, "-d", temp)
        and has_content(uosc / "main.lua")
        and configure_buttons(uosc)
    ):
        return False
    (uosc / ".version").write_text(f"{UOSC_VERSION}\n", encoding="utf-8")
    fonts = MPV / "fonts"
    fonts.mkdir(exist_ok=True)
    for font in (temp / "fonts").iterdir():
        font.chmod(0o644)
        font.replace(fonts / font.name)
    replace_directory(uosc, SCRIPTS / "uosc", temp / "previous")
    return True


def install_thumbfast(temp):
    script = temp / "thumbfast.lua"
    if not run("curl", "-fsSL", "-o", script, THUMBFAST_URL) or not has_content(script):
        return False
    script.replace(SCRIPTS / "thumbfast.lua")
    (SCRIPTS / ".thumbfast-version").write_text(f"{THUMBFAST_COMMIT}\n", encoding="utf-8")
    return True


def install(name, version, installer):
    try:
        with tempfile.TemporaryDirectory(prefix=f".{name}.", dir=MPV) as temp:
            installed = installer(Path(temp))
    except OSError as error:
        warn(error)
        installed = False
    if installed:
        print(f"Installed {name} {version}")
    else:
        fail(f"Could not install {name} {version}")


def is_installed(script, version_file, version):
    return has_content(script) and read_text(version_file).strip() == version


def fetch_mpv_scripts():
    if not command_available("mpv", "uosc and thumbfast") or not command_available("unzip", "uosc"):
        return
    SCRIPTS.mkdir(parents=True, exist_ok=True)
    uosc = SCRIPTS / "uosc"
    if not is_installed(uosc / "main.lua", uosc / ".version", UOSC_VERSION):
        install("uosc", UOSC_VERSION, install_uosc)
    elif not configure_buttons(uosc):
        fail("Could not configure uosc window controls")
    if not is_installed(SCRIPTS / "thumbfast.lua", SCRIPTS / ".thumbfast-version", THUMBFAST_COMMIT):
        install("thumbfast", THUMBFAST_COMMIT[:7], install_thumbfast)
