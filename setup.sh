#!/usr/bin/env bash
set -e

link_config() {
  local command="$1"
  local source_file="$2"
  local link_path="$3"

  if ! command -v "$command" >/dev/null 2>&1; then
    printf 'Skipping %s: command missing from PATH\n' "$command" >&2
    return 0
  fi

  if [[ -L "$link_path" && "$link_path" -ef "$source_file" ]]; then
    return 0
  fi

  if [[ ! -e "$source_file" ]]; then
    printf 'Missing source: %s\n' "$source_file" >&2
    return 1
  fi

  mkdir -p -- "$(dirname -- "$link_path")"
  ln -sT -- "$source_file" "$link_path"
}

repo_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)"
config_dir="$HOME/.config"
data_dir="${XDG_DATA_HOME:-$HOME/.local/share}"

# One link per line: <command> <source, relative to repo> <target>.
# A link is skipped when <command> isn't installed.
while read -r command source target; do
  [[ -z "$command" || "$command" == \#* ]] && continue
  link_config "$command" "$repo_dir/$source" "$target"
done <<LINKS
# Terminal & CLI
kitty                 kitty.conf                                $config_dir/kitty/kitty.conf
kitty                 mocha.conf                                $config_dir/kitty/mocha.conf
tmux                  .tmux.conf                                $HOME/.tmux.conf
starship              starship.toml                             $config_dir/starship.toml
git                   git/config                                $config_dir/git/config
lazygit               lazygit.yml                               $config_dir/lazygit/config.yml
fastfetch             fastfetch/config.jsonc                    $config_dir/fastfetch/config.jsonc
fastfetch             fastfetch/logo.ansi                       $config_dir/fastfetch/logo.ansi
btop                  btop/btop.conf                            $config_dir/btop/btop.conf
btop                  btop/themes/catppuccin-mocha.theme        $config_dir/btop/themes/catppuccin-mocha.theme
fc-match              fontconfig/fonts.conf                     $config_dir/fontconfig/fonts.conf
brave                 brave-flags.conf                          $config_dir/brave-flags.conf

# Hyprland
hyprland              hypr/hyprland.lua                         $config_dir/hypr/hyprland.lua
hyprland              hypr/screenshot.sh                        $config_dir/hypr/screenshot.sh
hyprpaper             hypr/hyprpaper.conf                       $config_dir/hypr/hyprpaper.conf
hypridle              hypr/hypridle.conf                        $config_dir/hypr/hypridle.conf
hyprlock              hypr/hyprlock.conf                        $config_dir/hypr/hyprlock.conf
hyprland              icons/default/index.theme                 $data_dir/icons/default/index.theme
hyprland              xdg-desktop-portal/hyprland-portals.conf  $config_dir/xdg-desktop-portal/hyprland-portals.conf
hyprland              xdg-desktop-portal/kde-theme.conf         $config_dir/systemd/user/plasma-xdg-desktop-portal-kde.service.d/theme.conf
hyprland              dolphin/CatppuccinMochaBlue.colors        $config_dir/xdg-desktop-portal-kde/kdeglobals

# Dolphin
dolphin               dolphin/CatppuccinMochaBlue.colors        $data_dir/color-schemes/CatppuccinMochaBlue.colors
dolphin               dolphin/org.kde.dolphin.desktop           $data_dir/applications/org.kde.dolphin.desktop

# Waybar & desktop tools
waybar                waybar/config.jsonc                       $config_dir/waybar/config.jsonc
waybar                waybar/style.css                          $config_dir/waybar/style.css
waybar                waybar/power_menu.xml                     $config_dir/waybar/power_menu.xml
waybar                waybar/popup.sh                           $config_dir/waybar/popup.sh
waybar                waybar/power-panel.py                     $config_dir/waybar/power-panel.py
waybar                start-menu-logos/archlinux-logo-blue.svg  $config_dir/waybar/start-logo.svg
fuzzel                fuzzel/fuzzel.ini                         $config_dir/fuzzel/fuzzel.ini
mako                  mako/config                               $config_dir/mako/config
gsimplecal            gsimplecal/config                         $config_dir/gsimplecal/config
gsimplecal            gsimplecal/gtk.css                        $data_dir/themes/gsimplecal-mocha/gtk-3.0/gtk.css
wiremix               wiremix/wiremix.toml                      $config_dir/wiremix/wiremix.toml
bluetui               bluetui/config.toml                       $config_dir/bluetui/config.toml
networkmanager_dmenu  networkmanager-dmenu/config.ini           $config_dir/networkmanager-dmenu/config.ini
networkmanager_dmenu  networkmanager-dmenu/bin/fuzzel           $config_dir/networkmanager-dmenu/bin/fuzzel
LINKS
