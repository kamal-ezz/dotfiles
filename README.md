# Dotfiles

Linux with Hyprland or KDE Plasma, and macOS.

```sh
git clone https://github.com/kamal-ezz/dotfiles.git ~/dotfiles
python3 ~/dotfiles/setup --check  # preview
python3 ~/dotfiles/setup
```

Setup installs packages on Arch, Fedora, Debian, Ubuntu, openSUSE and distros based on them. It lists what a
distro doesn't package, and never adds repositories. Fedora and Debian need one that has Hyprland. On any other
distro, install the programs first and setup links their configs. The login screen is only set up on Arch.

On macOS, install the tools first with `brew bundle --file ~/dotfiles/macos/Brewfile`.

## Logos

`linux/logos/logos.txt` has a line for each distro, starting with the `ID` in `/etc/os-release`. Any distro without one
uses `other`, which stays last.

- `image` is the logo in the bar: a full path, or the name of a file you put in `linux/logos/`.
- `symbol` and `name` start fastfetch's first line. The name is one word. Copy a symbol from the
  [Nerd Fonts cheat sheet](https://www.nerdfonts.com/cheat-sheet).

The large picture in fastfetch is `linux/fastfetch/logo.txt`.

## Layout

| Folder | Contents |
| --- | --- |
| `shared/` | Configs both systems use |
| `linux/` | Configs for Linux, including the login screen and wallpaper |
| `macos/` | Configs for the Mac, and its Brewfile |
| `setup/` | The installer; `links.py` lists where each config goes, `distros.py` the package names |
| `checks/` | Lint scripts for pre-commit, and the colour palette |
