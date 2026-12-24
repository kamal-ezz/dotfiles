# shellcheck shell=bash disable=SC2034,SC2154
# Variables shared with setup.sh and the other files trip those two checks.
# Packages, and the tools installed outside pacman. Sourced by setup.sh.

# The packages these configs use, from Arch's repos. setup.sh installs what's
# missing. One per line.
# The ISO builder sources this file and uses the Hyprland defaults.
desktop=hyprland
kde_packages=(plasma-meta plasma-login-manager)
mapfile -t hyprland_packages < <(
  grep -Ev '^[[:space:]]*(#|$)' <<'PACKAGES'
# The file chooser, Qt apps' theme, the polkit agent, and KWallet unlocked by
# the login password. Not xdg-desktop-portal-kde or plasma-integration: on
# Arch they bring in plasma-workspace and KWin.
xdg-desktop-portal-gtk
qt6ct
polkit-kde-agent
# Dolphin's "Open With" list: the menu file KDE finds apps through (see
# XDG_MENU_PREFIX in uwsm/env-hyprland)
archlinux-xdg-menu

# Login screen: greetd running ReGreet in Sway, its background made with
# ImageMagick
greetd
greetd-regreet
sway
imagemagick

# Hyprland session
hyprland
hyprland-guiutils
uwsm
hyprpaper
hypridle
hyprlock
hyprsunset
xdg-desktop-portal-hyprland
# Sets X11 apps' scale (Xft.dpi): see hypr/hyprland.lua
xorg-xrdb

# Bar, launcher, notifications and popups
quickshell
# WebP wallpapers in the picker
qt6-imageformats
fuzzel
mako
libnotify
# BlueZ pairing agent and USB device notifications
python-gobject
python-pyudev

# Hardware keys, screenshots and clipboard
brightnessctl
grim
slurp
cliphist

PACKAGES
)

mapfile -t common_packages < <(
  grep -Ev '^[[:space:]]*(#|$)' <<'PACKAGES'
# System services behind the bar's panels: network, Bluetooth, sound, battery
# and power profiles; udisks2 mounts drives in Dolphin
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

# Apps (Helium, the browser, is in aur_packages below). mpv-mpris lets the
# media keys (playerctl) reach mpv; unzip unpacks mpv's interface, uosc, in
# setup.sh.
ghostty
kitty
mpv
mpv-mpris
fnm
zathura
zathura-pdf-poppler
curl
unzip
# AppImages load libfuse.so.2 (FUSE 2): without it they exit at launch
fuse2

# Games and the Radeon Vulkan drivers (Steam needs multilib).
steam
wine
lutris
vulkan-radeon
lib32-vulkan-radeon

# The file manager, Dolphin, with its thumbnails and remote folders
dolphin
ffmpegthumbs
kdegraphics-thumbnailers
kio-extras

# The partition editor. It runs as root, and xhost lets root open its window
# on the user's display: without it, GParted quits with no message.
gparted
xorg-xhost

# Look and feel (Breeze is the Qt apps' widget style)
breeze
# GTK 3's own theme ignores the colours in gtk/gtk.css
adw-gtk-theme
breeze-cursors
papirus-icon-theme
ttf-jetbrains-mono-nerd
noto-fonts
noto-fonts-emoji
ttf-liberation

# Shell and CLI tools (fish is the login shell)
fish
zsh
zsh-autosuggestions
zsh-syntax-highlighting
starship
eza
zoxide
tmux
git
# delta is git's pager
git-delta
bat
neovim
# Neovim's live search, and building its syntax parsers
ripgrep
tree-sitter-cli
fastfetch
btop

# Repo tooling: the pre-commit hooks, Lua's syntax check, and qmllint
# (check_qml.sh)
pre-commit
lua
qt6-declarative
PACKAGES
)
packages=("${common_packages[@]}" "${hyprland_packages[@]}")

# Build Paru as the invoking user. makepkg asks before installing.
bootstrap_paru() (
  command -v paru >/dev/null && return 0
  local dir
  dir=$(mktemp -d) || return 1
  trap 'rm -r -- "$dir"' EXIT
  git clone --depth 1 https://aur.archlinux.org/paru.git "$dir/paru" &&
    cd "$dir/paru" && makepkg -si
)

# From the AUR, installed with Paru. CachyOS has these in its own repos.
aur_packages=(helium-browser-bin)

# Packages first, as each link below is skipped while its app is missing.
# Only asks for sudo when something is missing; pacman lists it and asks first.
# pacman -T prints what isn't installed, counting packages that provide a name
# (rustup for rust). -Syu, as Arch doesn't support partial upgrades.
# Declining or failing stops setup.sh: going on would link configs whose apps
# are missing, over ones that work.
install_packages() {
  local missing output
  command_available pacman "the packages" || exit 1
  if ! pacman-conf --repo-list | grep -Fxq multilib; then
    printf 'Enable [multilib] in /etc/pacman.conf for Steam and rerun setup.\n' >&2
    exit 1
  fi
  if is_cachyos; then
    # CachyOS packages Paru and Helium itself, so nothing is built from the AUR.
    packages+=(paru "${aur_packages[@]}")
  elif ! command -v paru >/dev/null; then
    packages+=(base-devel)
  fi
  if ! command -v pipx >/dev/null; then
    packages+=(python-pipx)
  fi
  # pacman -T returns 127 for missing dependencies. A database error must
  # stop installation instead of looking like an empty package list.
  output=$(pacman -T "${packages[@]}") || [[ $? == 127 ]] || exit 1
  mapfile -t missing < <(printf '%s' "$output")
  if ((${#missing[@]})); then
    printf 'Installing: %s\n' "${missing[*]}"
    if ! sudo pacman -Syu --needed "${missing[@]}"; then
      printf '\nStopped: the packages were not installed, and no config was changed.\n' >&2
      exit 1
    fi
  fi

  is_cachyos && return 0
  bootstrap_paru || { record_failure; return; }
  output=$(pacman -T "${aur_packages[@]}") || [[ $? == 127 ]] || exit 1
  mapfile -t missing < <(printf '%s' "$output")
  ((${#missing[@]})) || return 0
  paru -S --needed "${missing[@]}" || record_failure
}

install_yt_dlp() {
  # curl-cffi provides browser impersonation, Deno handles YouTube challenges.
  if [[ -d "$(pipx environment --value PIPX_LOCAL_VENVS)/yt-dlp" ]]; then
    if ! pipx runpip yt-dlp show curl-cffi >/dev/null 2>&1; then
      pipx inject yt-dlp curl-cffi || record_failure
    fi
  else
    pipx install 'yt-dlp[default,curl-cffi,deno]' || record_failure
  fi
}

install_node_lts() {
  local fnm_env version
  command_available fnm "Node.js LTS" || return 0
  if ! (fnm_env=$(fnm env --shell bash) &&
        eval "$fnm_env" &&
        fnm install --lts --use &&
        version=$(fnm current) &&
        fnm default "$version"); then
    record_failure
  fi
}

install_bun() {
  local dir="${BUN_INSTALL:-$HOME/.bun}"
  [[ -x "$dir/bin/bun" ]] && return 0

  # Let the installer find Bun after extraction so it skips editing config.fish.
  if ! curl -fsSL https://bun.sh/install |
    BUN_INSTALL="$dir" PATH="$dir/bin:$PATH" SHELL=/bin/fish bash; then
    record_failure
  fi
}
