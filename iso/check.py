"""Check a generated profile without mounting filesystems or installing packages."""

import re
import subprocess
import sys
from pathlib import Path

import yaml


def require(condition, message):
    if not condition:
        raise SystemExit(message)


profile = Path(sys.argv[1])
root = profile / "airootfs"
skel = root / "etc/skel"
installer = root / "root/image/calamares"
packages = set((profile / "packages.x86_64").read_text().split())
require("kdialog" in packages, "Missing desktop picker")
for desktop, required in (("hyprland", {"hyprland", "greetd"}), ("kde", {"plasma-meta", "plasma-login-manager"})):
    manifest = set((root / f"root/{desktop}.packages").read_text().split())
    require(required <= manifest <= packages, f"Invalid {desktop} package list")
aur = {}
for line in Path(__file__).with_name("aur.lock").read_text().splitlines():
    name, commit = line.split()
    require(re.fullmatch("[a-f0-9]{40}", commit), f"Invalid revision for {name}")
    aur[name] = commit
require(aur.keys() <= packages, "AUR lock and package list disagree")
subprocess.run(
    ["pacman", "--config", str(profile / "pacman.conf"), "-Sp", *sorted(packages - aur.keys())],
    stdout=subprocess.DEVNULL,
    check=True,
)
for relative in (
    ".config/hypr/current-wallpaper",
    ".config/hypr/hyprland.lua",
    ".config/quickshell/shell.qml",
    ".config/ghostty/config.ghostty",
    ".config/fish/config.fish",
    ".zshrc",
):
    require((skel / relative).is_file(), f"Missing skeleton file {relative}")
for path in skel.rglob("*"):
    require(path.name not in {".ssh", ".gnupg", ".git", ".env", ".netrc"}, f"Private file {path}")
    if path.is_symlink():
        target = path.readlink()
        if target.is_absolute():
            require(target.parent == Path("/usr/lib/systemd/user"), f"Unexpected system link {path}")
        else:
            require(path.resolve().is_relative_to(skel) and path.exists(), f"Bad link {path}")
permissions = (profile / "profiledef.sh").read_text().splitlines()
for script in (
    "root/customize_airootfs.sh",
    "usr/local/lib/arch-live",
    "usr/local/bin/start-installer",
    "usr/local/lib/prepare-target",
):
    subprocess.run(["bash", "-n", str(root / script)], check=True)
    if script.startswith("usr/local/"):
        require(f'file_permissions[/{script}]="0:0:755"' in permissions, f"Missing Archiso mode for {script}")
settings = yaml.safe_load((installer / "settings.conf").read_text())
require(settings["prompt-install"], "Installation confirmation must be enabled")
steps = settings["sequence"][1]["exec"]
require(
    steps.index("unpackfs")
    < steps.index("shellprocess")
    < steps.index("users")
    < steps.index("initcpio")
    < steps.index("bootloader")
    < steps.index("umount"),
    "Invalid installer sequence",
)
modules = {p.stem: yaml.safe_load(p.read_text()) for p in (installer / "modules").glob("*.conf")}
require(modules["partition"]["efi"]["mountPoint"] == "/boot", "Expected ESP at /boot")
entry = modules["unpackfs"]["unpack"][0]
require(entry["source"] == "/run/archiso/bootmnt/arch/x86_64/airootfs.sfs", "Bad live source")
for path in entry["exclude"]:
    require((root / path.lstrip("/")).exists(), f"Missing live-only path {path}")
require("/usr/local/lib/arch-live" in entry["exclude"], "Live login would be installed")
print(f"Profile checks passed for {len(packages)} packages including {len(aur)} AUR recipes.")
