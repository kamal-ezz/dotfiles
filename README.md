# Dotfiles

Personal configuration for an Arch Linux + Hyprland desktop, themed with
Catppuccin Mocha throughout.

## Install

```sh
git clone <this repo> ~/dotfiles && cd ~/dotfiles

# 1. Packages from the official repos
grep -Ev '^\s*(#|$)' packages.txt | sudo pacman -S --needed -

# 2. AUR extras (with paru or another helper)
paru -S brave-bin

# 3. Link everything into place and enable the session services
./setup.sh

# 4. Lint hooks for this repo (optional)
pre-commit install
```

Then log out and back in so Hyprland starts the services.

The fuzzel launcher uses the *Breeze Chameleon Dark* icon theme, installed by
hand into `~/.local/share/icons`. Without it fuzzel falls back to the default
icon theme.

## What `setup.sh` does

- **Links** each config to where its program reads it. The table in
  `setup.sh` lists every link. A link is skipped when its program isn't
  installed.
- **Moves conflicts aside.** If a real file (or a link pointing elsewhere) is
  in the way, it is renamed to `<target>.bak.<timestamp>`, and the list is
  printed at the end. Nothing is overwritten.
- **Enables user services** that Hyprland's `graphical-session.target` starts
  with the session, restarts if they crash and stops on logout:
  `waybar`, `hyprpaper`, `hypridle`, `hyprsunset`, `hyprpolkitagent` and
  `cliphist`. Restart one with `systemctl --user restart waybar`.
- **Enables GNOME Keyring** for Brave and the Secrets portal.
- **Reports missing packages** from `packages.txt`.

It is safe to rerun at any time.

## Keybindings

`SUPER` is the main modifier.

| Keys | Action |
| --- | --- |
| `SUPER + SPACE` | App launcher (fuzzel) |
| `SUPER + K` | Terminal (kitty) |
| `SUPER + B` | Browser (Brave) |
| `SUPER + F` | File manager (Dolphin) |
| `SUPER + SHIFT + V` | Clipboard history |
| `SUPER + Q` | Close window |
| `SUPER + V` | Toggle floating |
| `SUPER + C` | Center floating window |
| `SUPER + P` | Pseudo-tile |
| `SUPER + SHIFT + P` | Pin floating window across workspaces |
| `SUPER + J` | Toggle split direction |
| `F11` | Toggle fullscreen |
| `SUPER + N` / `SUPER + SHIFT + N` | Dismiss latest / all notifications |
| `SUPER + D` | Do Not Disturb (critical alerts still show) |
| `SUPER + W` | Night light on / off |
| `SUPER + ←↑→↓` | Move focus |
| `SUPER + SHIFT + ←↑→↓` | Move window |
| `SUPER + CTRL + ←↑→↓` | Resize window (hold to repeat) |
| `SUPER + 1…0` | Go to workspace 1–10 |
| `SUPER + SHIFT + 1…0` | Send window to workspace 1–10 |
| `SUPER + Tab` / `SUPER + SHIFT + Tab` / `SUPER + scroll` | Next / previous workspace |
| Three-finger swipe | Switch workspace |
| `SUPER + S` | Show or hide the scratchpad |
| `SUPER + CTRL + S` | Send window to the scratchpad |
| `SUPER + drag` / `SUPER + right-drag` | Move / resize with the mouse |
| `SUPER + L` | Lock screen |
| `SUPER + M` | Log out |
| `Print` or `SUPER + SHIFT + S` | Screenshot an area (saved to `~/Pictures/Screenshots` and copied) |
| `SHIFT + Print` | Screenshot the whole screen (saved to `~/Pictures/Screenshots` and copied) |
| `ALT + SHIFT` | Switch keyboard layout (English / Arabic) |
| Brightness keys / `SHIFT +` brightness keys | Brightness in 5% / 1% steps |
| `SUPER +` brightness keys | Night light cooler / warmer |

Fullscreen apps get their own workspace, whether they launch fullscreen or
enter it later. Exiting fullscreen returns the window to its original workspace.

Volume, brightness and media keys work as labelled, including on the lock
screen, and show a short popup.

## Waybar

Clicking a module opens its popup, and clicking again (or opening another)
closes it: the Arch logo opens the launcher, the clock a calendar, volume
`wiremix`, Bluetooth `bluetui`, network a Wi-Fi picker, and the bell,
brightness and battery their menus. `waybar/popup.sh` handles the toggling.

As in Plasma's system tray, each icon gathers related controls:

| Icon | Menu | Right-click |
| --- | --- | --- |
| Bell | Do Not Disturb, clear all, show last | Do Not Disturb |
| Brightness (a moon while night light is on) | Brightness, night light, warmer / cooler, schedule | Night light |
| Battery | Power profile, block sleep and screen locking | |

A coffee cup appears next to the battery while sleep is blocked. The arrow on
the left reveals the clipboard, Bluetooth and tray apps. Scroll brightness or
volume to adjust them.

The battery shows its level and turns green on the charger; hover for time
left, power draw and health. Warnings pop up at 20%, 10% and 5% and clear once
you plug in. The lock screen shows the level too.

## Night light

`hypr/hyprsunset.conf` sets 3500 K from 20:00 to 07:00 (local time). Manual
changes last until the next scheduled switch.

## Repo hooks

`pre-commit` runs `shellcheck` and `shfmt` on the shell scripts and a Lua
syntax check on `hypr/*.lua`. Hyprland reloads its config as soon as it
changes, so a syntax error would otherwise reach the running session.
