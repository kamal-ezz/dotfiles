import platform
import re
import shutil
import subprocess
import sys
from collections.abc import Callable
from dataclasses import dataclass

from common import capture

PYTHON = f"python{sys.version_info.major}{sys.version_info.minor}"

FAMILIES = {
    "arch": "arch",
    "fedora": "fedora",
    "debian": "debian",
    "ubuntu": "debian",
    "opensuse": "suse",
    "suse": "suse",
}

NAMES = """
arch                  fedora                           debian                                suse
networkmanager        NetworkManager                   network-manager                       NetworkManager
bluez-utils           -                                -                                     -
pipewire-pulse        pipewire-pulseaudio              pipewire-pulse                        pipewire-pulseaudio
power-profiles-daemon tuned-ppd|power-profiles-daemon  power-profiles-daemon|tuned-ppd       power-profiles-daemon|tuned-ppd
dconf                 dconf                            dconf-cli                             dconf
kwallet               kf6-kwallet                      kwallet6                              kwalletd6
kwallet-pam           pam-kwallet                      libpam-kwallet5                       pam_kwallet6
fuse2                 fuse-libs                        libfuse2t64|libfuse2                  libfuse2
steam                 steam                            steam-installer                       steam
vulkan-radeon         mesa-vulkan-drivers              mesa-vulkan-drivers                   libvulkan_radeon
lib32-vulkan-radeon   -                                -                                     libvulkan_radeon-32bit
xorg-xhost            xhost                            x11-xserver-utils                     xhost
xorg-xrdb             xrdb                             x11-xserver-utils                     xrdb
breeze                plasma-breeze                    kde-style-breeze                      breeze6-style
breeze-cursors        breeze-cursor-theme              breeze-cursor-theme                   breeze6-cursors
adw-gtk-theme         adw-gtk3-theme                   adw-gtk-theme                         adw-gtk-theme
noto-fonts            google-noto-sans-fonts           fonts-noto-core                       google-noto-sans-fonts
noto-fonts-arabic     google-noto-sans-arabic-fonts    -                                     google-noto-sans-arabic-fonts
noto-fonts-emoji      google-noto-color-emoji-fonts    fonts-noto-color-emoji                google-noto-coloremoji-fonts
ttf-liberation        liberation-fonts-all             fonts-liberation                      liberation-fonts
fd                    fd-find                          fd-find                               fd
poppler               poppler-utils                    poppler-utils                         poppler-tools
tree-sitter-cli       tree-sitter-cli                  tree-sitter-cli                       tree-sitter
pre-commit            pre-commit                       pre-commit                            PYTHON-pre-commit
lua                   lua                              lua5.4                                lua54
qt6-declarative       qt6-qtdeclarative-devel          qt6-declarative-dev-tools             qt6-declarative-tools
python-pipx           pipx                             pipx                                  PYTHON-pipx
archlinux-xdg-menu    -                                -                                     -
greetd                -                                -                                     -
greetd-regreet        -                                -                                     -
sway                  -                                -                                     -
polkit-kde-agent      polkit-kde                       polkit-kde-agent-1                    polkit-kde-agent-6
imagemagick           ImageMagick                      imagemagick                           ImageMagick
hyprland-guiutils     hyprland-guiutils                hyprland-guiutils|hyprland-qtutils    hyprland-guiutils
qt6-imageformats      qt6-qtimageformats               qt6-image-formats-plugins             qt6-imageformats
libqalculate          qalculate                        qalc                                  qalculate
gtk4                  gtk4                             libgtk-4-1                            libgtk-4-1
mako                  mako                             mako-notifier                         mako
libnotify             libnotify                        libnotify-bin                         libnotify-tools
python-gobject        python3-gobject                  python3-gi                            PYTHON-gobject
python-pyudev         python3-pyudev                   python3-pyudev                        PYTHON-pyudev
plasma-meta           plasma-desktop                   kde-plasma-desktop                    patterns-kde-kde_plasma
plasma-nm             plasma-nm                        plasma-nm                             plasma6-nm
plasma-pa             plasma-pa                        plasma-pa                             plasma6-pa
kscreen               kscreen                          kscreen                               kscreen6
bluedevil             bluedevil                        bluedevil                             bluedevil6
powerdevil            powerdevil                       powerdevil                            powerdevil6
plasma-login-manager  plasma-login-manager             -                                     -
"""


def read_release():
    try:
        return platform.freedesktop_os_release()
    except OSError:
        return {}


def find_family(release):
    for name in (release.get("ID", ""), *release.get("ID_LIKE", "").split()):
        if name in FAMILIES:
            return FAMILIES[name]
    return "arch" if shutil.which("pacman") else None


RELEASE = read_release()
DISTRO = RELEASE.get("NAME", "this distro")
FAMILY = find_family(RELEASE)


def package_choices(package, family):
    header, *rows = [line.split() for line in NAMES.strip().splitlines()]
    names = next((row[header.index(family)] for row in rows if row[0] == package), package)
    return [] if names == "-" else names.replace("PYTHON", PYTHON).split("|")


def rpm_installed():
    return {line.split()[0] for line in capture("rpm", "-qa", "--provides").splitlines() if line}


def dnf_available(names):
    return set(capture("sudo", "dnf", "-q", "repoquery", "--available", "--queryformat", "%{name}\n", *names).split())


def zypper_available(names):
    found = capture("zypper", "--quiet", "--xmlout", "search", "--match-exact", "--type", "package", *names)
    return set(re.findall(r'<solvable [^>]*\bname="([^"]+)"', found))


def apt_installed():
    lines = capture("dpkg-query", "--show", "--showformat", "${db:Status-Status} ${Package}\n").splitlines()
    return {line.split()[1] for line in lines if line.startswith("installed ")}


def apt_available(names):
    found = capture("apt-cache", "--no-all-versions", "show", *names, stderr=subprocess.DEVNULL)
    return set(re.findall(r"^Package: (\S+)", found, flags=re.M))


def i386_enabled():
    return "i386" in capture("dpkg", "--print-foreign-architectures").split()


@dataclass(frozen=True)
class PackageManager:
    install: tuple[str, ...]
    refresh: tuple[str, ...]
    installed: Callable[[], set[str]]
    available: Callable[[list[str]], set[str]]


MANAGERS = {
    "fedora": PackageManager(("dnf", "install"), ("dnf", "makecache"), rpm_installed, dnf_available),
    "debian": PackageManager(("apt-get", "install"), ("apt-get", "update"), apt_installed, apt_available),
    "suse": PackageManager(("zypper", "install"), ("zypper", "refresh"), rpm_installed, zypper_available),
}
