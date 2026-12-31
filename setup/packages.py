import os
import shutil
import sys
import tempfile
from pathlib import Path

from common import (
    HOME,
    Results,
    capture,
    command_available,
    record_failure,
    run,
    warn,
)

PACKAGES = """
wl-clipboard
jq

gtk4-devel
gtk4-layer-shell-devel
libadwaita-devel
fontconfig-devel
freetype-devel
harfbuzz-devel
libglvnd-devel
gettext

kitty
mpv
mpv-mpris
fnm
okular
unzip
fuse-libs

steam
wine
lutris

ffmpegthumbs
kdegraphics-thumbnailers

gparted

google-noto-sans-fonts
google-noto-sans-arabic-fonts
google-noto-color-emoji-fonts
liberation-fonts-all

eza
zoxide
tmux
git
neovim
fd-find
fzf
7zip
poppler-utils
ripgrep
tree-sitter-cli
fastfetch

pre-commit
lua
pipx
""".split()

RPM_FUSION = "https://mirrors.rpmfusion.org/{0}/fedora/rpmfusion-{0}-release-{1}.noarch.rpm"
STOPPED = "\nStopped: the packages were not installed, and no config was changed."


def installed_packages():
    return {line.split()[0] for line in capture("rpm", "-qa", "--provides").splitlines() if line}


def available_packages(names):
    return set(capture("sudo", "dnf", "-q", "repoquery", "--available", "--queryformat", "%{name}\n", *names).split())


def enable_rpm_fusion(installed):
    release = capture("rpm", "-E", "%fedora")
    missing = [
        RPM_FUSION.format(name, release)
        for name in ("free", "nonfree")
        if f"rpmfusion-{name}-release" not in installed
    ]
    if missing and not run("sudo", "dnf", "install", *missing):
        record_failure()


def install_packages():
    if not command_available("dnf", "the packages"):
        sys.exit(1)
    installed = installed_packages()
    missing = [name for name in PACKAGES if name not in installed]
    if not missing:
        return

    if "steam" in missing:
        enable_rpm_fusion(installed)
    if not run("sudo", "dnf", "makecache"):
        warn(STOPPED)
        sys.exit(1)
    available = available_packages(PACKAGES)
    if not available:
        warn(f"Could not read Fedora's package lists.{STOPPED}")
        sys.exit(1)
    names = [name for name in missing if name in available]
    Results.unavailable += [name for name in missing if name not in available and not shutil.which(name)]
    if names:
        print(f"Installing: {' '.join(names)}")
        if not run("sudo", "dnf", "install", *names):
            warn(STOPPED)
            sys.exit(1)


def install_yt_dlp():
    if not command_available("pipx", "yt-dlp"):
        return
    if not (Path(capture("pipx", "environment", "--value", "PIPX_LOCAL_VENVS")) / "yt-dlp").is_dir():
        if not run("pipx", "install", "yt-dlp[default,curl-cffi,deno]"):
            record_failure()
    elif not run("pipx", "runpip", "yt-dlp", "show", "curl-cffi", quiet=True):
        if not run("pipx", "inject", "yt-dlp", "curl-cffi"):
            record_failure()


def install_node_lts():
    if not command_available("fnm", "Node.js LTS"):
        return
    if not (run("fnm", "install", "--lts") and run("fnm", "default", "lts-latest")):
        record_failure()


def install_bun():
    directory = Path(os.environ.get("BUN_INSTALL") or HOME / ".bun")
    if os.access(directory / "bin/bun", os.X_OK):
        return
    env = {
        **os.environ,
        "BUN_INSTALL": str(directory),
        "PATH": f"{directory}/bin:{os.environ.get('PATH', '')}",
        "SHELL": "/bin/sh",
    }
    with tempfile.TemporaryDirectory(prefix="bun.") as temp:
        installer = f"{temp}/install"
        downloaded = run("curl", "-fsSL", "-o", installer, "https://bun.sh/install")
        if not downloaded or not run("bash", installer, env=env):
            record_failure()
            return
