#!/usr/bin/env bash
set -u

popups=(start clipboard wifi volume bluetooth calendar)
uid="$(id -u)"

popup_process() {
  local action="$1"
  case "$2" in
  start) "$action" -u "$uid" -x fuzzel ;;
  clipboard) "$action" -u "$uid" -f '[f]uzzel --dmenu --namespace=clipboard' ;;
  wifi) "$action" -u "$uid" -f '[n]etworkmanager_dmenu' ;;
  volume) "$action" -u "$uid" -f '^kitty --class wiremix' ;;
  bluetooth) "$action" -u "$uid" -f '^kitty --class bluetui' ;;
  calendar) "$action" -u "$uid" -x gsimplecal ;;
  esac
}

is_open() {
  popup_process pgrep "$1" >/dev/null || return
  [[ "$1" != start ]] || { ! is_open wifi && ! is_open clipboard; }
}

close() {
  if [[ "$1" == wifi ]]; then
    popup_process pkill wifi
    popup_process pkill start
  else
    popup_process pkill "$1"
  fi
}

open() {
  case "$1" in
  start) exec fuzzel ;;
  clipboard)
    if ! command -v cliphist >/dev/null 2>&1; then
      exec notify-send --app-name=Clipboard "Clipboard history" "cliphist is not installed"
    fi
    # Decode only a real pick: piping a cancelled or empty menu into wl-copy would empty the clipboard.
    selection="$(cliphist list | fuzzel --dmenu --namespace=clipboard --placeholder='Search clipboard')" || exit 0
    [[ -n "$selection" ]] || exit 0
    cliphist decode <<<"$selection" | wl-copy
    ;;
  wifi)
    nmcli device wifi rescan >/dev/null 2>&1 &
    PATH="$HOME/.config/networkmanager-dmenu/bin:$PATH" exec networkmanager_dmenu
    ;;
  volume) exec kitty --class wiremix -e wiremix ;;
  bluetooth) exec kitty --class bluetui -e bluetui ;;
  calendar) GTK_THEME=gsimplecal-mocha exec gsimplecal ;;
  esac
}

target="${1:-}"
valid=false
for popup in "${popups[@]}"; do
  [[ "$popup" == "$target" ]] && valid=true
done
if ! "$valid"; then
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
