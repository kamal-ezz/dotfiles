# shellcheck shell=bash disable=SC2034,SC2154

desktop=hyprland
kde_packages=(plasma-meta plasma-login-manager)
mapfile -t hyprland_packages < <(
  grep -Ev '^[[:space:]]*(#|$)' <<'PACKAGES'
xdg-desktop-portal-gtk
qt6ct
polkit-kde-agent
archlinux-xdg-menu

greetd
greetd-regreet
sway
imagemagick

hyprland
hyprland-guiutils
uwsm
hyprpaper
hypridle
hyprlock
hyprsunset
xdg-desktop-portal-hyprland
xorg-xrdb

quickshell
qt6-imageformats
fuzzel
mako
libnotify
python-gobject
python-pyudev

brightnessctl
grim
slurp
cliphist

PACKAGES
)

mapfile -t common_packages < <(
  grep -Ev '^[[:space:]]*(#|$)' <<'PACKAGES'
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

ghostty
kitty
mpv
mpv-mpris
fnm
zathura
zathura-pdf-poppler
curl
unzip
fuse2

steam
wine
lutris
vulkan-radeon
lib32-vulkan-radeon

dolphin
ffmpegthumbs
kdegraphics-thumbnailers
kio-extras

gparted
xorg-xhost

breeze
adw-gtk-theme
breeze-cursors
papirus-icon-theme
ttf-jetbrains-mono-nerd
noto-fonts
noto-fonts-emoji
ttf-liberation

fish
starship
eza
zoxide
tmux
git
git-delta
bat
neovim
ripgrep
tree-sitter-cli
fastfetch
btop

pre-commit
lua
qt6-declarative
PACKAGES
)
packages=("${common_packages[@]}" "${hyprland_packages[@]}")

bootstrap_paru() (
  command -v paru >/dev/null && return 0
  local dir
  dir=$(mktemp -d) || return 1
  trap 'rm -r -- "$dir"' EXIT
  git clone --depth 1 https://aur.archlinux.org/paru.git "$dir/paru" &&
    cd "$dir/paru" && makepkg -si
)

aur_packages=(helium-browser-bin)

install_packages() {
  local missing output i
  command_available pacman "the packages" || exit 1
  if ! pacman-conf --repo-list | grep -Fxq multilib; then
    printf 'Enable [multilib] in /etc/pacman.conf for Steam and rerun setup.\n' >&2
    exit 1
  fi
  if is_cachyos; then
    packages+=(paru "${aur_packages[@]}")
    for i in "${!packages[@]}"; do
      [[ ${packages[i]} == starship ]] && unset "packages[i]"
    done
  elif ! command -v paru >/dev/null; then
    packages+=(base-devel)
  fi
  if ! command -v pipx >/dev/null; then
    packages+=(python-pipx)
  fi
  # pacman -T returns 127 for missing packages. Anything else is an error.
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

  if ! curl -fsSL https://bun.sh/install |
    BUN_INSTALL="$dir" PATH="$dir/bin:$PATH" SHELL=/bin/fish bash; then
    record_failure
  fi
}
