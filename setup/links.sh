# shellcheck shell=bash disable=SC2034,SC2154
# Variables shared with setup.sh and the other files trip those two checks.
# The config links, and the checks made before touching anything. Sourced by setup.sh.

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
fish                  fish/config.fish                          $config_dir/fish/config.fish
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
