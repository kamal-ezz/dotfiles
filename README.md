# Dotfiles

CachyOS (or plain Arch Linux) with Hyprland or KDE Plasma, fish and Catppuccin
Mocha.

## Setup

Run as your regular user. On plain Arch, first enable `[multilib]` in
`/etc/pacman.conf`; CachyOS already has it.

```sh
git clone https://github.com/kamal-ezz/dotfiles.git ~/dotfiles
cd ~/dotfiles
./setup.sh --check       # Preview Hyprland links
./setup.sh --check --kde # Preview Plasma links
./setup.sh               # Choose a desktop
```

Pass `--hyprland` or `--kde` to skip the prompt. Setup can upgrade
the system, install packages (from the AUR only on plain Arch), make fish your
shell, change default apps, and back up existing configs. The new login manager
takes effect on reboot. `setup.sh` runs the steps, which are in [`setup/`](setup).

On Hyprland, **Super + W** opens the wallpaper picker (`~/Pictures/Wallpapers`).
**Super + Shift + W** toggles Night Light.

## Live ISO

[Build the UEFI live ISO and offline installer](iso/README.md)
