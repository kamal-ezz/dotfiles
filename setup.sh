#!/usr/bin/env bash
set -uo pipefail

repo_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)"
config_dir="$HOME/.config"
data_dir="${XDG_DATA_HOME:-$HOME/.local/share}"
stamp="$(date +%Y%m%d-%H%M%S)"

failures=0
backups=()

command_available() {
  local command="$1" target="$2"
  command -v "$command" >/dev/null 2>&1 && return 0
  printf 'Skipping %s: %s is not installed\n' "$target" "$command" >&2
  return 1
}

link_config() {
  local command="$1" source_file="$2" link_path="$3"
  command_available "$command" "$link_path" || return 0

  if [[ -L "$link_path" && "$link_path" -ef "$source_file" ]]; then
    return 0
  fi

  if [[ ! -e "$source_file" ]]; then
    printf 'Missing source: %s\n' "$source_file" >&2
    failures=$((failures + 1))
    return 0
  fi

  if [[ -e "$link_path" || -L "$link_path" ]]; then
    local backup="$link_path.bak.$stamp"
    if ! mv -- "$link_path" "$backup"; then
      failures=$((failures + 1))
      return 0
    fi
    backups+=("$backup")
  fi

  mkdir -p -- "$(dirname -- "$link_path")"
  if ln -sT -- "$source_file" "$link_path"; then
    printf 'Linked %s\n' "$link_path"
  else
    failures=$((failures + 1))
  fi
}

enable_service() {
  local command="$1" unit="$2"
  command_available "$command" "$unit" || return 0

  if systemctl --user is-enabled --quiet "$unit" 2>/dev/null; then
    return 0
  fi

  if systemctl --user enable --quiet "$unit"; then
    printf 'Enabled %s (starts with the next graphical session)\n' "$unit"
  else
    failures=$((failures + 1))
  fi
}

# One link per line: <command> <source, relative to repo> <target>.
while read -r command source target; do
  [[ -z "$command" || "$command" == \#* ]] && continue
  link_config "$command" "$repo_dir/$source" "$target"
done <<LINKS
# Shell, terminal & CLI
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

# Plasma and desktop integration
cliphist                              systemd/cliphist.service                  $config_dir/systemd/user/cliphist.service
kwin_wayland                          icons/default/index.theme                 $data_dir/icons/default/index.theme
/usr/lib/xdg-desktop-portal-kde       xdg-desktop-portal/kde-theme.conf          $config_dir/systemd/user/plasma-xdg-desktop-portal-kde.service.d/theme.conf
/usr/lib/xdg-desktop-portal-kde       dolphin/CatppuccinMochaBlue.colors         $config_dir/xdg-desktop-portal-kde/kdeglobals

# Dolphin
dolphin               dolphin/CatppuccinMochaBlue.colors        $data_dir/color-schemes/CatppuccinMochaBlue.colors
dolphin               dolphin/org.kde.dolphin.desktop           $data_dir/applications/org.kde.dolphin.desktop

# Desktop tools
fuzzel                fuzzel/fuzzel.ini                         $config_dir/fuzzel/fuzzel.ini
gsimplecal            gsimplecal/config                         $config_dir/gsimplecal/config
gsimplecal            gsimplecal/gtk.css                        $data_dir/themes/gsimplecal-mocha/gtk-3.0/gtk.css
wiremix               wiremix/wiremix.toml                      $config_dir/wiremix/wiremix.toml
bluetui               bluetui/config.toml                       $config_dir/bluetui/config.toml
networkmanager_dmenu  networkmanager-dmenu/config.ini           $config_dir/networkmanager-dmenu/config.ini
networkmanager_dmenu  networkmanager-dmenu/bin/fuzzel           $config_dir/networkmanager-dmenu/bin/fuzzel
LINKS

systemctl --user daemon-reload
enable_service cliphist cliphist.service

if command -v pacman >/dev/null 2>&1; then
  mapfile -t missing < <(grep -Evh '^[[:space:]]*(#|$)' "$repo_dir/packages.txt" | xargs pacman -T)
  if ((${#missing[@]})); then
    printf '\nMissing packages (from packages.txt): %s\n' "${missing[*]}"
    printf 'Install them with: sudo pacman -S --needed %s\n' "${missing[*]}"
  fi
fi

if ((${#backups[@]})); then
  printf '\nMoved aside (delete once you have checked them):\n'
  printf '  %s\n' "${backups[@]}"
fi

if ((failures)); then
  printf '\n%d step(s) failed, see the messages above.\n' "$failures" >&2
  exit 1
fi
