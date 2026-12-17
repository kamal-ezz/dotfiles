#!/usr/bin/env bash
# Run by mkarchiso in the image chroot. The installer copies this read-only tree.
set -euo pipefail
# Fail during the build if Archiso stripped a required executable bit.
for helper in /usr/local/lib/{arch-live,prepare-target} /usr/local/bin/start-installer /etc/skel/.config/hypr/*.sh; do
  [[ -x $helper ]] || { echo "Not executable: $helper" >&2; exit 1; }
done
cd /root/image
cp -r calamares/. /etc/calamares/
# Keep the stock Calamares artwork but remove upstream sample OS names.
desc=$(find /etc/calamares /usr/share/calamares -path '*/branding/default/branding.desc' -print -quit)
sed -i -E 's/^( +)(productName|shortProductName|versionedName|shortVersionedName):.*/\1\2: Arch Linux/;
  s/^( +)(version|shortVersion):.*/\1\2: rolling/;
  s/^( +)bootloaderEntryName:.*/\1bootloaderEntryName: Arch/' "$desc"
# Its launcher asks for a root password, which the live system does not have.
# arch-install.desktop starts the installer instead.
rm /usr/share/applications/calamares.desktop
# Fail the build if the AUR package omitted a module used by settings.conf.
python - <<'PY'
from pathlib import Path
import yaml
root = Path('/usr/lib/calamares/modules')
for step in yaml.safe_load(Path('/etc/calamares/settings.conf').read_text())['sequence']:
    for name in next(iter(step.values())):
        if not (root / name / 'module.desc').is_file():
            raise SystemExit(f'Missing Calamares module: {name}')
PY
install -Dm644 -t /etc/greetd greetd/{config.toml,sway.conf,regreet.toml,regreet.css,background.jpg}
install -Dm644 greetd/pam /etc/pam.d/greetd
for session in sway hyprland; do
  install -Dm644 greetd/hidden-session.desktop "/etc/greetd/data/wayland-sessions/$session.desktop"
done
install -Dm644 -t /usr/share/plymouth/themes/mocha mocha/*
plymouth-set-default-theme mocha
sed -i '/^#\[multilib\]$/,+1s/^#//' /etc/pacman.conf
# Pacman expands these variables.
# shellcheck disable=SC2016
printf '%s\n' 'Server = https://geo.mirror.pkgbuild.com/$repo/os/$arch' > /etc/pacman.d/mirrorlist
sed -i 's/^#en_US.UTF-8 UTF-8/en_US.UTF-8 UTF-8/' /etc/locale.gen
locale-gen
passwd -l root
systemctl enable NetworkManager bluetooth power-profiles-daemon greetd
# Make sure the live account is never present in the source filesystem.
if getent passwd live; then exit 1; fi
cd /
rm -r /root/image
