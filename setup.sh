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
link_config fc-match "$repo_dir/fontconfig/conf.d/20-chrome-grayscale.conf" "$config_dir/fontconfig/conf.d/20-chrome-grayscale.conf"
link_config btop "$repo_dir/btop/themes/catppuccin-mocha.theme" "$config_dir/btop/themes/catppuccin-mocha.theme"
link_config starship "$repo_dir/starship.toml" "$config_dir/starship.toml"
link_config lazygit "$repo_dir/lazygit.yml" "$config_dir/lazygit/config.yml"
