# Dotfiles

Personal configuration for an Arch Linux and KDE Plasma, themed with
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

Log out and back in to start the clipboard history service.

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
- **Enables clipboard history** through the `cliphist` user service.
- **Reports missing packages** from `packages.txt`.

It is safe to rerun at any time.

## Repo hooks

`pre-commit` runs `shellcheck` and `shfmt` on the shell scripts.
