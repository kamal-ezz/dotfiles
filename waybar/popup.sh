#!/usr/bin/env bash
set -u

popups=(start wifi volume bluetooth calendar power)

is_open() {
  case "$1" in
  start) pgrep -x fuzzel >/dev/null && ! is_open wifi ;;
  wifi) pgrep -f '[n]etworkmanager_dmenu' >/dev/null ;;
  volume) pgrep -f '^kitty --class wiremix' >/dev/null ;;
  bluetooth) pgrep -f '^kitty --class bluetui' >/dev/null ;;
  calendar) pgrep -x gsimplecal >/dev/null ;;
  power) pgrep -f '[p]ower-panel.py' >/dev/null ;;
  esac
}

close() {
  case "$1" in
  start) pkill -x fuzzel ;;
  wifi)
    pkill -f '[n]etworkmanager_dmenu'
    pkill -x fuzzel
    ;;
  volume) pkill -f '^kitty --class wiremix' ;;
  bluetooth) pkill -f '^kitty --class bluetui' ;;
  calendar) pkill -x gsimplecal ;;
  power) pkill -f '[p]ower-panel.py' ;;
  esac
}

open() {
  case "$1" in
  start) exec fuzzel ;;
  wifi)
    nmcli device wifi rescan >/dev/null 2>&1 &
    PATH="$HOME/.config/networkmanager-dmenu/bin:$PATH" exec networkmanager_dmenu
    ;;
  volume) exec kitty --class wiremix -e wiremix ;;
  bluetooth) exec kitty --class bluetui -e bluetui ;;
  calendar) GTK_THEME=gsimplecal-mocha exec gsimplecal ;;
  power) exec python3 "$HOME/.config/waybar/power-panel.py" ;;
  esac
}

target="${1:-}"
if [[ ! " ${popups[*]} " =~ " $target " ]]; then
  names="${popups[*]}"
  printf 'Usage: %s %s\n' "$0" "${names// /|}" >&2
  exit 2
fi

if is_open "$target"; then
  close "$target"
  exit 0
fi

for popup in "${popups[@]}"; do
  if is_open "$popup"; then
    close "$popup"
  fi
done

open "$target"
