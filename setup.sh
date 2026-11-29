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

link_config kitty "$repo_dir/mocha.conf" "$config_dir/kitty/mocha.conf"
link_config kitty "$repo_dir/kitty.conf" "$config_dir/kitty/kitty.conf"
link_config tmux "$repo_dir/.tmux.conf" "$HOME/.tmux.conf"
link_config git "$repo_dir/git/config" "$config_dir/git/config"
link_config fastfetch "$repo_dir/fastfetch/config.jsonc" "$config_dir/fastfetch/config.jsonc"
link_config btop "$repo_dir/btop/btop.conf" "$config_dir/btop/btop.conf"
link_config fc-match "$repo_dir/fontconfig/fonts.conf" "$config_dir/fontconfig/fonts.conf"
link_config fastfetch "$repo_dir/fastfetch/logo.ansi" "$config_dir/fastfetch/logo.ansi"
link_config btop "$repo_dir/btop/themes/catppuccin-mocha.theme" "$config_dir/btop/themes/catppuccin-mocha.theme"
link_config starship "$repo_dir/starship.toml" "$config_dir/starship.toml"
link_config lazygit "$repo_dir/lazygit.yml" "$config_dir/lazygit/config.yml"
link_config brave "$repo_dir/brave-flags.conf" "$config_dir/brave-flags.conf"
link_config hyprland "$repo_dir/hypr/hyprland.lua" "$config_dir/hypr/hyprland.lua"
link_config hyprpaper "$repo_dir/hypr/hyprpaper.conf" "$config_dir/hypr/hyprpaper.conf"
link_config hypridle "$repo_dir/hypr/hypridle.conf" "$config_dir/hypr/hypridle.conf"
link_config hyprlock "$repo_dir/hypr/hyprlock.conf" "$config_dir/hypr/hyprlock.conf"
link_config hyprland "$repo_dir/hypr/screenshot.sh" "$config_dir/hypr/screenshot.sh"
link_config hyprland "$repo_dir/icons/default/index.theme" "${XDG_DATA_HOME:-$HOME/.local/share}/icons/default/index.theme"
link_config hyprland "$repo_dir/xdg-desktop-portal/hyprland-portals.conf" "$config_dir/xdg-desktop-portal/hyprland-portals.conf"
link_config hyprland "$repo_dir/xdg-desktop-portal/kde-theme.conf" "$config_dir/systemd/user/plasma-xdg-desktop-portal-kde.service.d/theme.conf"
link_config hyprland "$repo_dir/dolphin/CatppuccinMochaBlue.colors" "$config_dir/xdg-desktop-portal-kde/kdeglobals"
link_config dolphin "$repo_dir/dolphin/CatppuccinMochaBlue.colors" "${XDG_DATA_HOME:-$HOME/.local/share}/color-schemes/CatppuccinMochaBlue.colors"
link_config dolphin "$repo_dir/dolphin/org.kde.dolphin.desktop" "${XDG_DATA_HOME:-$HOME/.local/share}/applications/org.kde.dolphin.desktop"
link_config waybar "$repo_dir/waybar/config.jsonc" "$config_dir/waybar/config.jsonc"
link_config waybar "$repo_dir/waybar/style.css" "$config_dir/waybar/style.css"
link_config waybar "$repo_dir/waybar/power_menu.xml" "$config_dir/waybar/power_menu.xml"
link_config waybar "$repo_dir/waybar/popup.sh" "$config_dir/waybar/popup.sh"
link_config waybar "$repo_dir/waybar/power-panel.py" "$config_dir/waybar/power-panel.py"
link_config waybar "$repo_dir/start-menu-logos/archlinux-logo-blue.svg" "$config_dir/waybar/start-logo.svg"
link_config fuzzel "$repo_dir/fuzzel/fuzzel.ini" "$config_dir/fuzzel/fuzzel.ini"
link_config gsimplecal "$repo_dir/gsimplecal/config" "$config_dir/gsimplecal/config"
link_config gsimplecal "$repo_dir/gsimplecal/gtk.css" "$HOME/.local/share/themes/gsimplecal-mocha/gtk-3.0/gtk.css"
link_config wiremix "$repo_dir/wiremix/wiremix.toml" "$config_dir/wiremix/wiremix.toml"
link_config bluetui "$repo_dir/bluetui/config.toml" "$config_dir/bluetui/config.toml"
link_config networkmanager_dmenu "$repo_dir/networkmanager-dmenu/config.ini" "$config_dir/networkmanager-dmenu/config.ini"
link_config networkmanager_dmenu "$repo_dir/networkmanager-dmenu/bin/fuzzel" "$config_dir/networkmanager-dmenu/bin/fuzzel"
link_config mako "$repo_dir/mako/config" "$config_dir/mako/config"
