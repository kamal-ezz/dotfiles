#!/usr/bin/env bash
set -uo pipefail

repo_dir="$(CDPATH='' cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)" || exit 1
config_dir="$HOME/.config"
data_dir="${XDG_DATA_HOME:-$HOME/.local/share}"
stamp="$(date +%Y%m%d-%H%M%S)"
# UWSM's autostart target for Hyprland. It comes after the graphical session
# is up, as the services need a display.
# (wayland-session@hyprland.desktop.target would be a dependency loop: the
# session waits for that target, which would wait for the services.)
session_target="wayland-session-xdg-autostart@hyprland.desktop.target"

failures=0
backups=()

# Missing commands skip a step. Count errors and continue with independent
# steps. Helpers return nonzero when their caller must stop dependent work.
# report_results sets the final exit status from the accumulated count.
record_failure() {
  failures=$((failures + 1))
}

command_available() {
  local command="$1" target="$2"
  command -v "$command" >/dev/null 2>&1 && return 0
  printf 'Skipping %s: %s is not installed\n' "$target" "$command" >&2
  return 1
}

link_config() {
  local command="$1" source_file="$2" link_path="$3" backup="" suffix=0
  command_available "$command" "$link_path" || return 0

  if [[ -L "$link_path" && "$link_path" -ef "$source_file" ]]; then
    return 0
  fi

  if [[ ! -e "$source_file" ]]; then
    printf 'Missing source: %s\n' "$source_file" >&2
    record_failure
    return 0
  fi

  if [[ -e "$link_path" || -L "$link_path" ]]; then
    backup="$link_path.bak.$stamp"
    while [[ -e "$backup" || -L "$backup" ]]; do
      suffix=$((suffix + 1))
      backup="$link_path.bak.$stamp.$suffix"
    done
    if ! mv -nT -- "$link_path" "$backup" || [[ -e "$link_path" || -L "$link_path" ]]; then
      printf 'Could not back up %s\n' "$link_path" >&2
      record_failure
      return 0
    fi
  fi

  if mkdir -p -- "$(dirname -- "$link_path")" && ln -sT -- "$source_file" "$link_path"; then
    printf 'Linked %s\n' "$link_path"
  else
    record_failure
    if [[ -n "$backup" ]] && mv -nT -- "$backup" "$link_path" && [[ ! -e "$backup" && ! -L "$backup" ]]; then
      printf 'Restored %s after link failure\n' "$link_path" >&2
      return 0
    fi
  fi
  if [[ -n "$backup" ]]; then
    backups+=("$backup")
  fi
}

session_service() {
  local command="$1" unit="$2" target="${3:-$session_target}"
  command_available "$command" "$unit" || return 0

  if [[ -e "$config_dir/systemd/user/$target.wants/$unit" ]]; then
    return 0
  fi

  if systemctl --user --quiet add-wants "$target" "$unit"; then
    printf 'Enabled %s (starts with the next Hyprland session)\n' "$unit"
  else
    record_failure
  fi
}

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

# Shell and CLI tools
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

# From the AUR, installed with Paru.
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
  command -v paru >/dev/null || packages+=(base-devel)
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

  bootstrap_paru || { record_failure; return; }
  output=$(pacman -T "${aur_packages[@]}") || [[ $? == 127 ]] || exit 1
  mapfile -t missing < <(printf '%s' "$output")
  ((${#missing[@]})) || return 0
  paru -S --needed "${missing[@]}" || record_failure
}

# Arch enables no service on install. These are the ones the bar's panels
# talk to (UPower starts on demand).
enable_system_services() {
  local unit
  for unit in NetworkManager.service bluetooth.service power-profiles-daemon.service; do
    systemctl cat "$unit" >/dev/null 2>&1 || continue
    systemctl is-enabled --quiet "$unit" && continue
    if sudo systemctl enable --now "$unit"; then
      printf 'Enabled %s\n' "$unit"
    else
      record_failure
    fi
  done
}

login_shell() {
  command_available zsh "the login shell" || return 0
  [[ "$(getent passwd "$USER" | cut -d: -f7)" == */zsh ]] && return 0
  if sudo usermod --shell "$(command -v zsh)" "$USER"; then
    printf 'zsh is the login shell from the next login\n'
  else
    record_failure
  fi
}

# Links to configs this repo no longer has (they point into it, at nothing).
# What's in the backups (*.bak.*) stays for you to delete.
prune_links() {
  local link
  while IFS= read -r -d '' link; do
    if [[ ${1:-} == --check ]]; then
      printf 'Would remove stale link %s\n' "$link"
    elif rm -f -- "$link"; then
      printf 'Removed %s: its config is gone\n' "$link"
    else
      record_failure
    fi
  done < <(
    find "$HOME" -maxdepth 1 -xtype l -lname "$repo_dir/*" ! -path '*.bak.*' -print0
    find "$config_dir" "$data_dir" -maxdepth 4 -xtype l -lname "$repo_dir/*" ! -path '*.bak.*' -print0 2>/dev/null
  )
}

# One link per line: <command> <source, relative to repo> <target>.
link_configs() {
  local command source target
  while read -r command source target; do
    [[ -z "$command" || "$command" == \#* ]] && continue
    if [[ ! -e "$repo_dir/$source" ]]; then
      printf 'Missing source: %s\n' "$source" >&2
      record_failure
    elif [[ ($source == hypr/*.sh || $source == uwsm/fumon/notify-send) && ! -x "$repo_dir/$source" ]]; then
      printf 'Not executable: %s\n' "$source" >&2
      record_failure
    elif [[ ${1:-} == --validate ]]; then
      continue
    elif [[ ${1:-} != --check ]]; then
      link_config "$command" "$repo_dir/$source" "$target"
    elif [[ -L "$target" && "$target" -ef "$repo_dir/$source" ]]; then
      continue
    elif ! command_available "$command" "$target"; then
      continue
    elif [[ -e "$target" || -L "$target" ]]; then
      printf 'Would back up and link %s\n' "$target"
    else
      printf 'Would link %s\n' "$target"
    fi
  done < <(config_links)
}

config_links() {
  cat <<LINKS
# Shell, terminal & CLI
zsh                   zsh/zshrc                                 $HOME/.zshrc
zsh                   zsh/zshenv                                $HOME/.zshenv
ghostty               ghostty/config.ghostty                    $config_dir/ghostty/config.ghostty
ghostty               ghostty/tabs.css                          $config_dir/ghostty/tabs.css
kitty                 kitty.conf                                $config_dir/kitty/kitty.conf
kitty                 catppuccin-mocha.conf                     $config_dir/kitty/catppuccin-mocha.conf
tmux                  .tmux.conf                                $HOME/.tmux.conf
nvim                  nvim                                      $config_dir/nvim
starship              starship.toml                             $config_dir/starship.toml
git                   git/config                                $config_dir/git/config
bat                   bat/config                                $config_dir/bat/config
fastfetch             fastfetch/config.jsonc                    $config_dir/fastfetch/config.jsonc
btop                  btop/btop.conf                            $config_dir/btop/btop.conf
btop                  btop/themes/catppuccin-mocha.theme        $config_dir/btop/themes/catppuccin-mocha.theme
fc-match              fontconfig/fonts.conf                     $config_dir/fontconfig/fonts.conf

dolphin               dolphin/CatppuccinMocha.colors            $data_dir/color-schemes/CatppuccinMocha.colors

# GTK apps' colours
gsettings             gtk/gtk.css                               $config_dir/gtk-3.0/gtk.css
gsettings             gtk/gtk.css                               $config_dir/gtk-4.0/gtk.css

# mpv
mpv                   mpv/mpv.conf                              $config_dir/mpv/mpv.conf
mpv                   mpv/input.conf                            $config_dir/mpv/input.conf
mpv                   mpv/script-opts/uosc.conf                 $config_dir/mpv/script-opts/uosc.conf
mpv                   mpv/scripts/playlists.lua                 $config_dir/mpv/scripts/playlists.lua
mpv                   mpv/scripts/desktop.lua                   $config_dir/mpv/scripts/desktop.lua
LINKS
  [[ $desktop == hyprland ]] || return 0
  cat <<LINKS
# Qt and KDE apps: the cursor for apps that don't get it from Hyprland, and
# their colours (theme_kde_apps also puts them in kdeglobals, for Dolphin)
qt6ct                 qt6ct/qt6ct.conf                          $config_dir/qt6ct/qt6ct.conf
qt6ct                 qt6ct/colors/catppuccin-mocha.conf        $config_dir/qt6ct/colors/catppuccin-mocha.conf
hyprland              icons/default/index.theme                 $data_dir/icons/default/index.theme
# Hyprland
hyprland              hypr/hyprland.lua                         $config_dir/hypr/hyprland.lua
hyprland              hypr/appearance.lua                       $config_dir/hypr/appearance.lua
hyprland              hypr/animations.lua                       $config_dir/hypr/animations.lua
hyprland              hypr/input.lua                            $config_dir/hypr/input.lua
hyprland              hypr/binds.lua                            $config_dir/hypr/binds.lua
hyprland              hypr/windows.lua                          $config_dir/hypr/windows.lua
hyprland              hypr/screenshot.sh                        $config_dir/hypr/screenshot.sh
hyprland              hypr/session.sh                           $config_dir/hypr/session.sh
brightnessctl         hypr/brightness.sh                        $config_dir/hypr/brightness.sh
brightnessctl         hypr/kbdlight.sh                          $config_dir/hypr/kbdlight.sh
hyprsunset            hypr/nightlight.sh                        $config_dir/hypr/nightlight.sh
qs                    hypr/battery.sh                           $config_dir/hypr/battery.sh
wpctl                 hypr/volume.sh                            $config_dir/hypr/volume.sh
mako                  hypr/dnd.sh                               $config_dir/hypr/dnd.sh
mako                  hypr/usb_notify.py                        $config_dir/hypr/usb_notify.py
fuzzel                hypr/unlock_drive.py                      $config_dir/hypr/unlock_drive.py
systemd-inhibit       hypr/keepawake.sh                         $config_dir/hypr/keepawake.sh
hyprpaper             hypr/hyprpaper.conf                       $config_dir/hypr/hyprpaper.conf
hypridle              hypr/hypridle.conf                        $config_dir/hypr/hypridle.conf
hyprlock              hypr/hyprlock.conf                        $config_dir/hypr/hyprlock.conf
hyprsunset            hypr/hyprsunset.conf                      $config_dir/hypr/hyprsunset.conf
uwsm                  uwsm/env-hyprland                         $config_dir/uwsm/env-hyprland
uwsm                  uwsm/fumon/notify-send                    $config_dir/uwsm/fumon/notify-send
uwsm                  systemd/fumon.service.d/readable-names.conf $config_dir/systemd/user/fumon.service.d/readable-names.conf
hyprland              xdg-desktop-portal/hyprland-portals.conf  $config_dir/xdg-desktop-portal/hyprland-portals.conf
cliphist              systemd/cliphist.service                  $config_dir/systemd/user/cliphist.service
/usr/lib/polkit-kde-authentication-agent-1 systemd/polkit-agent.service $config_dir/systemd/user/polkit-agent.service
/usr/lib/pam_kwallet_init systemd/kwallet-pam.service $config_dir/systemd/user/kwallet-pam.service

# Quickshell and desktop services
qs                    quickshell                               $config_dir/quickshell
qs                    systemd/moonlight-shell.service           $config_dir/systemd/user/moonlight-shell.service
mako                  systemd/notification-log.service          $config_dir/systemd/user/notification-log.service
mako                  systemd/usb-notify.service                $config_dir/systemd/user/usb-notify.service
fuzzel                systemd/unlock-drive.service              $config_dir/systemd/user/unlock-drive.service
fuzzel                fuzzel/fuzzel.ini                         $config_dir/fuzzel/fuzzel.ini
mako                  mako/config                               $config_dir/mako/config
LINKS
}

# Check the entire checkout before upgrading packages or moving any links.
# The greeter files are copied as root and the two directories are linked whole.
check_sources() {
  local source
  local sources=(nvim/init.lua)
  link_configs "$1"
  if [[ $desktop == hyprland ]]; then
    sources+=(greetd/{config.toml,hidden-session.desktop,pam,regreet.css,regreet.toml,sway.conf} \
      wallpapers/851.jpg quickshell/{shell.qml,notification_log.py,charge.sh,clipboard.sh,wallpaper.sh})
  fi
  for source in "${sources[@]}"; do
    if [[ ! -s "$repo_dir/$source" ]]; then
      printf 'Missing or empty source: %s\n' "$source" >&2
      record_failure
    fi
  done
}

# Seed the picker without replacing a user's wallpaper or selection.
install_wallpaper() {
  local pictures image
  pictures=$(xdg-user-dir PICTURES) || { record_failure; return; }
  image="$pictures/Wallpapers/851.jpg"
  if [[ ! -e "$image" ]]; then
    if ! mkdir -p -- "$pictures/Wallpapers" ||
      ! cp -nT -- "$repo_dir/wallpapers/851.jpg" "$image"; then
      record_failure
      return
    fi
  fi
  if [[ ! -e "$wallpaper" ]]; then
    link_config hyprpaper "$image" "$wallpaper"
  fi
}

# KDE apps also take colours, icons and their terminal from kdeglobals, which
# Plasma's settings would write. The colour scheme is copied in whole, as KDE
# apps read the colours from there, and again when its file changes.
theme_kde_apps() {
  local scheme="$repo_dir/dolphin/CatppuccinMocha.colors" file="$config_dir/kdeglobals"
  local hash line group=""
  command_available kwriteconfig6 "the KDE apps' theme" || return 0
  set_kde() { kwriteconfig6 --file "$file" --group "$1" --key "$2" -- "$3"; }

  hash="$(sha1sum <"$scheme" | cut -d' ' -f1)"
  if [[ "$(kreadconfig6 --file "$file" --group General --key ColorSchemeHash)" != "$hash" ]]; then
    while IFS= read -r line; do
      if [[ "$line" == \[*\] ]]; then
        group="${line:1:-1}"
      elif [[ "$line" == *=* ]] && ! set_kde "$group" "${line%%=*}" "${line#*=}"; then
        record_failure
        return 0
      fi
    done <"$scheme"
    set_kde General ColorSchemeHash "$hash" && printf 'KDE apps use Catppuccin Mocha\n'
  fi

  # Dolphin's Open Terminal (Shift+F4) starts Ghostty rather than Konsole, as
  # its own process: a running one would open the window in its own folder.
  # TerminalService would take precedence.
  # Without UiSettings' ColorScheme, KDE apps pick Breeze over the colours above.
  if ! set_kde Icons Theme Papirus-Dark ||
    ! set_kde UiSettings ColorScheme CatppuccinMocha ||
    ! set_kde KDE widgetStyle Breeze ||
    ! set_kde General TerminalApplication "ghostty --gtk-single-instance=false" ||
    ! kwriteconfig6 --file "$file" --group General --key TerminalService --delete; then
    record_failure
  fi
}

# GTK apps, and those that ask the portal (Helium), are dark too.
theme_gtk_apps() {
  local key value
  command_available gsettings "the GTK apps' theme" || return 0
  while read -r key value; do
    gsettings set org.gnome.desktop.interface "$key" "$value" || record_failure
  done <<'SETTINGS'
color-scheme prefer-dark
gtk-theme adw-gtk3-dark
icon-theme Papirus-Dark
cursor-theme breeze_cursors
cursor-size 24
SETTINGS
}

# mpv's interface, uosc, and thumbfast, which gives its timeline thumbnails,
# aren't packaged: fetch these versions into ~/.config/mpv. To update, change
# a version here (and uosc's checksum: GitHub lists it with the release).
uosc_version=5.13.0
uosc_sha256=4be9da3289285300fa374496c3f1bfd7bb20ac08e890d25bd5a06b28eebe4882
thumbfast_commit=3b02f84d6f1fd2fd94110357e06b989883420a8c

# Keep the installed interface available until the unpacked copy is ready.
# GNU mv exchanges the directories atomically on the same filesystem.
replace_uosc() {
  if [[ -e "$2" || -L "$2" ]]; then
    mv --exchange --no-copy -T -- "$1" "$2"
  else
    mv -T -- "$1" "$2"
  fi
}

# uosc groups all three window controls. Keep its native close button and
# let the title bar handle positioning, clicks and fading.
configure_uosc_buttons() {
  local bar="$1/elements/TopBar.lua"
  grep -Fq 'self.buttons = {close}' "$bar" && return 0
  sed -i "s/self\.buttons = options\.top_bar_controls == 'left' and {close, max, min} or {min, max, close}/self.buttons = {close}/" "$bar" &&
    grep -Fq 'self.buttons = {close}' "$bar"
}

fetch_mpv_scripts() {
  local mpv_dir="$config_dir/mpv" tmp
  [[ ${1:-} == --image ]] || command_available mpv "uosc and thumbfast" || return 0
  command_available unzip "uosc" || return 0
  mkdir -p -- "$mpv_dir/scripts" || {
    record_failure
    return 0
  }

  if [[ ! -s "$mpv_dir/scripts/uosc/main.lua" || "$(cat "$mpv_dir/scripts/uosc/.version" 2>/dev/null)" != "$uosc_version" ]]; then
    tmp="$(mktemp -d -- "$mpv_dir/.uosc.XXXXXXXX")" || {
      record_failure
      return 0
    }
    # The release has the scripts/ and fonts/ folders of an mpv config folder.
    if curl -fsSL -o "$tmp/uosc.zip" \
      "https://github.com/tomasklaen/uosc/releases/download/$uosc_version/uosc.zip" &&
      sha256sum --quiet -c <<<"$uosc_sha256  $tmp/uosc.zip" &&
      unzip -q "$tmp/uosc.zip" -d "$tmp" &&
      [[ -s "$tmp/scripts/uosc/main.lua" ]] &&
      configure_uosc_buttons "$tmp/scripts/uosc" &&
      printf '%s\n' "$uosc_version" >"$tmp/scripts/uosc/.version" &&
      install -Dm644 -t "$mpv_dir/fonts" -- "$tmp"/fonts/* &&
      replace_uosc "$tmp/scripts/uosc" "$mpv_dir/scripts/uosc"; then
      printf 'Installed uosc %s\n' "$uosc_version"
    else
      printf 'Could not install uosc %s\n' "$uosc_version" >&2
      record_failure
    fi
    rm -rf -- "$tmp"
  elif ! configure_uosc_buttons "$mpv_dir/scripts/uosc"; then
    printf 'Could not configure uosc window controls\n' >&2
    record_failure
  fi

  if [[ ! -s "$mpv_dir/scripts/thumbfast.lua" || "$(cat "$mpv_dir/scripts/.thumbfast-version" 2>/dev/null)" != "$thumbfast_commit" ]]; then
    tmp=$(mktemp -- "$mpv_dir/scripts/.thumbfast.XXXXXXXX") || {
      record_failure
      return 0
    }
    if curl -fsSL -o "$tmp" \
      "https://raw.githubusercontent.com/po5/thumbfast/$thumbfast_commit/thumbfast.lua" &&
      [[ -s "$tmp" ]] && mv -T -- "$tmp" "$mpv_dir/scripts/thumbfast.lua" &&
      printf '%s\n' "$thumbfast_commit" >"$mpv_dir/scripts/.thumbfast-version"; then
      printf 'Installed thumbfast %s\n' "${thumbfast_commit:0:7}"
    else
      rm -f -- "$tmp"
      printf 'Could not install thumbfast\n' >&2
      record_failure
    fi
  fi
}

default_browser() {
  command_available helium-browser "the default browser" || return 0
  [[ "$(xdg-settings get default-web-browser 2>/dev/null)" == helium.desktop ]] && return 0
  if xdg-settings set default-web-browser helium.desktop &&
    xdg-mime default helium.desktop application/xhtml+xml; then
    printf 'Helium is the default browser\n'
  else
    record_failure
  fi
}

# mpv plays video and audio: each such type its desktop entry lists.
default_player() {
  local types
  command_available mpv "the default player" || return 0
  [[ "$(xdg-mime query default video/mp4 2>/dev/null)" == mpv.desktop ]] && return 0
  mapfile -t types < <(sed -n 's/^MimeType=//p' /usr/share/applications/mpv.desktop |
    tr ';' '\n' | grep -E '^(audio|video)/')
  if ((${#types[@]})) && xdg-mime default mpv.desktop "${types[@]}"; then
    printf 'mpv is the default player\n'
  else
    record_failure
  fi
}

# VS Code keeps its passwords in KWallet, but outside Plasma it doesn't look
# there unless told to, and then finds none saved. (Don't pick its "Use weaker
# encryption" instead: that signs you out of everything it saved.)
vscode_password_store() {
  local argv="$HOME/.vscode/argv.json" done=0
  command_available code "VS Code's password store" || return 0
  grep -q '"password-store"' "$argv" 2>/dev/null && return 0
  if [[ ! -e "$argv" ]]; then
    mkdir -p -- "${argv%/*}" && printf '{\n\t"password-store": "kwallet6"\n}\n' >"$argv" && done=1
  elif grep -q '^{[[:space:]]*$' "$argv"; then
    # After the opening brace: the file VS Code writes has more keys below.
    sed -i '0,/^{[[:space:]]*$/s//{\n\t"password-store": "kwallet6",/' "$argv" && done=1
  fi
  if ((done)); then
    printf 'VS Code keeps its passwords in KWallet\n'
  else
    printf 'Could not add "password-store": "kwallet6" to %s\n' "$argv" >&2
    record_failure
  fi
}

# UWSM starts these services with Hyprland and stops them at logout.
# Each row lists the required command, unit and optional earlier target.
enable_session_services() {
  local command unit target
  if command_available uwsm "Hyprland session services"; then
    systemctl --user daemon-reload || record_failure
    while read -r command unit target; do
      [[ -z "$command" || "$command" == \#* ]] && continue
      session_service "$command" "$unit" "$target"
    done < <(session_units)
  fi
}

session_units() {
  cat <<SERVICES
qs                                                  moonlight-shell.service
hyprpaper                                           hyprpaper.service
hypridle                                            hypridle.service
hyprsunset                                          hyprsunset.service
mako                                                mako.service
fumon                                               fumon.service
/usr/lib/polkit-kde-authentication-agent-1          polkit-agent.service
cliphist                                            cliphist.service
fuzzel                                              unlock-drive.service
mako                                                notification-log.service
mako                                                usb-notify.service
/usr/lib/pam_kwallet_init                           kwallet-pam.service
SERVICES
}

# The login screen: greetd running ReGreet in Sway, styled like hyprlock
# (greetd/). The greeter runs as greetd's user, which can't read this home,
# so its files are copied to /etc, as root, when they differ.

# The greeter's background: the desktop's wallpaper (the bar's picker sets it)
# as setup.sh finds it, blurred and darkened as hyprlock shows it.
wallpaper="$config_dir/hypr/current-wallpaper"
greeter_cache="${XDG_CACHE_HOME:-$HOME/.cache}/regreet"
background_args=(-resize '2560x1440^' -gravity center -extent 2560x1440
  -blur 0x24 -modulate '60,90' -fill '#11111b' -colorize 12% -quality 92)

install_root() {
  local source="$1" target="$2"
  cmp -s -- "$source" "$target" && return 0
  if sudo install -Dm644 -- "$source" "$target"; then
    printf 'Installed %s\n' "$target"
  else
    record_failure
  fi
}

greeter_background() {
  local image="$greeter_cache/background.jpg" key
  # No wallpaper picked yet: the greeter stays plain until a rerun.
  [[ -e "$wallpaper" ]] || return 0
  command_available magick "the login screen's background" || return 1
  key="$(sha256sum <"$wallpaper") ${background_args[*]}"
  if [[ ! -s "$image" || "$(cat "$image.key" 2>/dev/null)" != "$key" ]]; then
    mkdir -p -- "$greeter_cache"
    if ! magick "$wallpaper" "${background_args[@]}" "$image"; then
      record_failure
      return 1
    fi
    printf '%s\n' "$key" >"$image.key"
  fi
  install_root "$image" /etc/greetd/background.jpg
}

login_screen() {
  local before=$failures
  command_available greetd "the login screen" || return 0
  command_available sway "the login screen" || return 0
  command_available regreet "the login screen" || return 0

  install_root "$repo_dir/greetd/sway.conf" /etc/greetd/sway.conf
  install_root "$repo_dir/greetd/hidden-session.desktop" /etc/greetd/data/wayland-sessions/sway.desktop
  install_root "$repo_dir/greetd/regreet.toml" /etc/greetd/regreet.toml
  install_root "$repo_dir/greetd/regreet.css" /etc/greetd/regreet.css
  install_root "$repo_dir/greetd/hidden-session.desktop" /etc/greetd/data/wayland-sessions/hyprland.desktop
  greeter_background || return 0
  install_root "$repo_dir/greetd/pam" /etc/pam.d/greetd

  # Swap login screens only once all of the above is in place.
  ((failures == before)) || return 0
  install_root "$repo_dir/greetd/config.toml" /etc/greetd/config.toml
  ((failures == before)) || return 0
  systemctl is-enabled --quiet greetd.service && return 0
  # --force takes the display-manager.service alias from the login manager that
  # has it (SDDM, say) in one step, so there's always one enabled. That one
  # isn't stopped, so the running session goes on.
  if sudo systemctl enable --force greetd.service; then
    printf 'greetd is the login screen from the next boot. If it doesn'\''t come up:\n'
    printf '  press Ctrl+Alt+F3 and log in; uwsm start hyprland-uwsm.desktop starts Hyprland,\n'
    printf '  and journalctl -b -u greetd and (as root) /var/log/regreet/log say why.\n'
  else
    record_failure
  fi
}

# SDDM, which Arch's Hyprland install comes with, goes once greetd runs in its
# place: on the first run after the reboot. Removed earlier, logging out would
# find no login screen, and there'd be none to go back to if greetd failed.
# pacman lists what goes and asks first.
remove_sddm() {
  pacman -Q sddm >/dev/null 2>&1 || return 0
  if ! systemctl is-enabled --quiet greetd.service || ! systemctl is-active --quiet greetd.service; then
    printf 'SDDM is still installed: reboot into greetd, then run setup.sh again to remove it\n'
    return 0
  fi
  sudo pacman -Rns sddm || record_failure
}

report_results() {
  if ((${#backups[@]})); then
    printf '\nMoved aside (delete once you have checked them):\n'
    printf '  %s\n' "${backups[@]}"
  fi

  if ((failures)); then
    printf '\n%d step(s) failed, see the messages above.\n' "$failures" >&2
    exit 1
  fi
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

  # Let the installer find Bun after extraction so it skips editing .zshrc.
  if ! curl -fsSL https://bun.sh/install |
    BUN_INSTALL="$dir" PATH="$dir/bin:$PATH" SHELL=/bin/zsh bash; then
    record_failure
  fi
}

main() {
  if [[ $# == 1 && $1 == --plymouth ]]; then
    sudo bash "$repo_dir/plymouth/install.sh"
    return $?
  fi
  local choice="" check=0 arg
  for arg in "$@"; do
    case "$arg" in
      --check) check=1 ;;
      --hyprland|--kde)
        if [[ -n $choice ]]; then
          printf 'Choose only one desktop.\n' >&2
          return 2
        fi
        choice=${arg#--} ;;
      *) printf 'Usage: %s [--check] [--hyprland | --kde] or %s --plymouth\n' "$0" "$0" >&2
         return 2 ;;
    esac
  done
  if ((check)) && [[ -z $choice ]]; then
    choice=hyprland
  fi
  while [[ -z $choice ]]; do
    printf 'Choose desktop [1] Hyprland or [2] KDE Plasma: ' >&2
    read -r choice || return 1
    case "${choice,,}" in
      1|hyprland) choice=hyprland ;;
      2|kde|plasma) choice=kde ;;
      *) printf 'Enter 1 or 2.\n' >&2; choice="" ;;
    esac
  done
  desktop=$choice
  if [[ $desktop == kde ]]; then
    packages=("${common_packages[@]}" "${kde_packages[@]}")
  fi
  if ((check)); then
    check_sources --check
    prune_links --check
    report_results
    return 0
  fi
  check_sources --validate
  ((failures == 0)) || report_results
  install_packages
  install_yt_dlp
  install_node_lts
  install_bun
  enable_system_services
  login_shell
  prune_links
  link_configs
  if [[ $desktop == hyprland ]]; then
    install_wallpaper
  fi
  theme_kde_apps
  theme_gtk_apps
  fetch_mpv_scripts
  default_browser
  default_player
  if command_available zathura "the PDF reader"; then
    xdg-mime default org.pwmt.zathura-pdf-poppler.desktop application/pdf || record_failure
  fi
  if [[ $desktop == hyprland ]]; then
    vscode_password_store
    enable_session_services
    login_screen
    if ((failures == 0)); then
      remove_sddm
    fi
  elif ! systemctl is-enabled --quiet plasmalogin.service; then
    if sudo systemctl enable --force plasmalogin.service; then
      printf 'Plasma Login Manager will start on the next boot.\n'
    else
      record_failure
    fi
  fi
  report_results
}

if [[ ${BASH_SOURCE[0]} == "$0" ]]; then
  main "$@"
fi
