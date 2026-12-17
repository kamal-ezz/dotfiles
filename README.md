# Dotfiles

My Arch Linux desktop with Hyprland or KDE Plasma and Catppuccin Mocha.

```sh
git clone https://github.com/kamal-ezz/dotfiles.git ~/dotfiles
cd ~/dotfiles
./setup.sh --check  # preview Hyprland links (use --check --kde for Plasma)
```

Run `./setup.sh` to choose Hyprland with greetd or KDE Plasma with Plasma
Login Manager. Pass `--hyprland` or `--kde` to skip the desktop prompt.
The selected login manager takes effect on the next boot. Review `setup.sh`
first. It can upgrade the system, change your shell and default apps,
and move existing configs to timestamped backups.

Enable `[multilib]` in `/etc/pacman.conf` before setup. Run setup as your regular
user. It builds Paru from the AUR if missing, installs `helium-browser-bin`
through Paru, and uses pacman for Steam, Wine, Lutris and Radeon Vulkan drivers.

On Hyprland, setup adds [851.jpg](wallpapers/851.jpg) as the default wallpaper if none is selected. Put additional wallpapers in `~/Pictures/Wallpapers`. Right-click an empty area of the desktop or press **Super + W** to open the wallpaper picker. **Super + Shift + W** toggles Night Light.

## Optional boot theme

Run `./setup.sh --plymouth` separately for the solid Mocha disk unlock screen.
This targets the Arch `linux` preset with a mounted `/boot`, the `encrypt` hook
and a unified kernel image at `/boot/EFI/Linux/arch-linux.efi`. It validates
the boot layout and backs up the images and configuration under `/var/backups/`.
If Plymouth is missing, setup runs a full system upgrade to install it and
takes another backup before applying the theme. It then adds `quiet splash` to `/etc/kernel/cmdline` and rebuilds the Linux preset.
The standard setup leaves the theme alone. Keep a bootable Arch USB handy
for recovery. Press Esc during the splash to see boot messages.

## Live ISO

See [the ISO build and VM test guide](iso/README.md) for the UEFI live desktop
and offline Calamares installer. Building an ISO is separate from running setup.
