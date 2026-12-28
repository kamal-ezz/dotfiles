import os
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

from common import (
    HOME,
    Results,
    capture,
    command_available,
    execute,
    record_failure,
    run,
    warn,
)
from distros import DISTRO, FAMILY, MANAGERS, RELEASE, i386_enabled, package_choices
from links import link_config

IS_CACHYOS = RELEASE.get("ID") == "cachyos"

COMMON = """
networkmanager
bluez
bluez-utils
pipewire
pipewire-pulse
upower
power-profiles-daemon
udisks2

wireplumber
xdg-utils
xdg-user-dirs
wl-clipboard
jq
playerctl
gsettings-desktop-schemas
dconf
kwallet
kwallet-pam
kwalletmanager

ghostty
kitty
mpv
mpv-mpris
fnm
okular
curl
unzip
fuse2

steam
wine
lutris
vulkan-radeon
lib32-vulkan-radeon

dolphin
ffmpegthumbs
kdegraphics-thumbnailers
kio-extras

gparted
xorg-xhost

breeze
adw-gtk-theme
breeze-cursors
papirus-icon-theme
ttf-jetbrains-mono-nerd
noto-fonts
noto-fonts-emoji
ttf-liberation

fish
starship
eza
zoxide
tmux
git
git-delta
bat
neovim
yazi
fd
fzf
7zip
poppler
ffmpegthumbnailer
ripgrep
tree-sitter-cli
fastfetch
btop

pre-commit
lua
qt6-declarative
""".split()

HYPRLAND = """
xdg-desktop-portal-gtk
qt6ct
polkit-kde-agent
archlinux-xdg-menu

greetd
greetd-regreet
sway
imagemagick

hyprland
hyprland-guiutils
uwsm
hyprpaper
hypridle
hyprlock
hyprsunset
xdg-desktop-portal-hyprland
xorg-xrdb

quickshell
qt6-imageformats
fuzzel
libqalculate
gocryptfs
gtk4
mako
libnotify
python-gobject
python-pyudev

brightnessctl
grim
slurp
wf-recorder
hyprpicker
cliphist
""".split()

KDE = ["plasma-meta", "plasma-login-manager"]
PLASMA_PARTS = ["plasma-nm", "plasma-pa", "kscreen", "bluedevil", "powerdevil"]
AUR = ["helium-browser-bin"]
STOPPED = "\nStopped: the packages were not installed, and no config was changed."


def missing_packages(packages):
    result = execute(["pacman", "-T", *packages], stdout=subprocess.PIPE)
    if result.returncode not in (0, 127):
        sys.exit(1)
    return result.stdout.split()


def wanted_packages(hyprland):
    packages = COMMON + (HYPRLAND if hyprland else KDE)
    if IS_CACHYOS:
        packages = [package for package in packages if package != "starship"] + ["paru", *AUR]
    elif not shutil.which("paru"):
        packages = [*packages, "base-devel"]
    if not shutil.which("pipx"):
        packages = [*packages, "python-pipx"]
    return packages


def bootstrap_paru():
    if shutil.which("paru"):
        return True
    with tempfile.TemporaryDirectory(prefix="paru.") as directory:
        checkout = f"{directory}/paru"
        return run("git", "clone", "--depth", "1", "https://aur.archlinux.org/paru.git", checkout) and run(
            "makepkg", "-si", cwd=checkout
        )


def install_on_arch(hyprland):
    if not command_available("pacman", "the packages"):
        sys.exit(1)
    if "multilib" not in capture("pacman-conf", "--repo-list").splitlines():
        warn("Enable [multilib] in /etc/pacman.conf for Steam and rerun setup.")
        sys.exit(1)

    missing = missing_packages(wanted_packages(hyprland))
    if missing:
        print(f"Installing: {' '.join(missing)}")
        if not run("sudo", "pacman", "-Syu", "--needed", *missing):
            warn(STOPPED)
            sys.exit(1)

    if IS_CACHYOS:
        return
    if not bootstrap_paru():
        record_failure()
        return
    missing = missing_packages(AUR)
    if missing and not run("paru", "-S", "--needed", *missing):
        record_failure()


def install_elsewhere(manager, hyprland):
    packages = [*COMMON, "noto-fonts-arabic", "python-pipx", *(HYPRLAND if hyprland else KDE + PLASMA_PARTS)]
    installed = manager.installed()
    wanted = {package: package_choices(package, FAMILY) for package in packages}
    missing = {name: choices for name, choices in wanted.items() if choices and not installed.intersection(choices)}
    if not missing:
        return

    if not run("sudo", *manager.refresh):
        warn(STOPPED)
        sys.exit(1)
    available = manager.available([name for choices in wanted.values() for name in choices])
    if not available:
        warn(f"Could not read {DISTRO}'s package lists.{STOPPED}")
        sys.exit(1)
    names, unavailable = [], []
    for package, choices in missing.items():
        name = next((name for name in choices if name in available), None)
        if name == "steam-installer" and not i386_enabled():
            warn("Skipping Steam: run sudo dpkg --add-architecture i386, then run setup again.")
        elif name:
            names.append(name)
        elif not shutil.which(package):
            unavailable.append(package)
    if "hyprland" in unavailable:
        warn(f"{DISTRO} doesn't package Hyprland. Add a repository that has it and rerun setup, or use --kde.")
        sys.exit(1)
    Results.unavailable += unavailable

    names = list(dict.fromkeys(names))
    if names:
        print(f"Installing: {' '.join(names)}")
        if not run("sudo", *manager.install, *names):
            warn(STOPPED)
            sys.exit(1)


def install_packages(hyprland):
    if FAMILY == "arch":
        install_on_arch(hyprland)
    elif FAMILY in MANAGERS:
        install_elsewhere(MANAGERS[FAMILY], hyprland)
    else:
        warn(f"Not installing packages: setup doesn't know {DISTRO}. Only programs you already have get their configs.")


def link_renamed_commands():
    directory = HOME / ".local/bin"
    for name, renamed in (("bat", "batcat"), ("fd", "fdfind")):
        command = shutil.which(renamed)
        if command and not shutil.which(name):
            link_config(None, Path(command), directory / name)
            os.environ["PATH"] = f"{directory}{os.pathsep}{os.environ['PATH']}"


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
    env.update(SHELL="/bin/fish", IS_BUN_AUTO_UPDATE="true")
    run(directory / "bin/bun", "completions", env=env, quiet=True)
