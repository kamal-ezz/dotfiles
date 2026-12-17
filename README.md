# Dotfiles

Arch Linux with Hyprland or KDE Plasma and Catppuccin Mocha.

## Setup

Enable `[multilib]` in `/etc/pacman.conf` and run as your regular user.

```sh
git clone https://github.com/kamal-ezz/dotfiles.git ~/dotfiles
cd ~/dotfiles
./setup.sh --check       # Preview Hyprland links
./setup.sh --check --kde # Preview Plasma links
./setup.sh               # Choose a desktop
```

Pass `--hyprland` or `--kde` to skip the prompt. [Setup](setup.sh) can upgrade
Arch, install AUR packages, change your shell and default apps, and back up
existing configs. The new login manager takes effect on reboot.

On Hyprland, **Super + W** opens the wallpaper picker (`~/Pictures/Wallpapers`).
**Super + Shift + W** toggles Night Light.

## Optional boot theme

`./setup.sh --plymouth` backs up and rebuilds the Arch `linux` boot images
and may upgrade the system. Use only with a mounted `/boot`, the `encrypt`
hook and a unified kernel image at `/boot/EFI/Linux/arch-linux.efi`.

## Live ISO

[Build the UEFI live ISO and offline installer](iso/README.md)
