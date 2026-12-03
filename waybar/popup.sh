#!/usr/bin/env bash
set -u

popups=(start clipboard wifi volume bluetooth calendar display power notifications)
menus=(display power notifications)
uid="$(id -u)"
hypr="$HOME/.config/hypr"

popup_process() {
  local action="$1"
  case "$2" in
  start) "$action" -u "$uid" -x fuzzel ;;
  clipboard) "$action" -u "$uid" -f '[f]uzzel --dmenu --namespace=clipboard' ;;
  wifi) "$action" -u "$uid" -f '[n]etworkmanager_dmenu' ;;
  volume) "$action" -u "$uid" -f '^kitty --class wiremix' ;;
  bluetooth) "$action" -u "$uid" -f '^kitty --class bluetui' ;;
  calendar) "$action" -u "$uid" -x gsimplecal ;;
  display | power | notifications) "$action" -u "$uid" -f "[f]uzzel --dmenu --namespace=menu-$2" ;;
  esac
}

is_open() {
  popup_process pgrep "$1" >/dev/null || return
  [[ "$1" == start ]] || return 0
  local other
  for other in wifi clipboard "${menus[@]}"; do
    ! is_open "$other" || return 1
  done
}

menu() {
  local name="$1" prompt="$2"
  shift 2
  printf '%s\n' "$@" |
    fuzzel --dmenu --namespace="menu-$name" --index --anchor top-right --x-margin 8 --y-margin 8 \
      --width 42 --lines "$#" --prompt "$prompt  "
}

run() {
  local cmd
  read -ra cmd <<<"$1"
  "$hypr/${cmd[0]}" "${cmd[@]:1}"
}

display_menu() {
  local pct night mode text choice
  local items=("󰃞  Brightness 25%" "󰃟  Brightness 50%" "󰃠  Brightness 75%" "󰃠  Brightness 100%")
  local actions=("brightness.sh set 25" "brightness.sh set 50" "brightness.sh set 75" "brightness.sh set 100")
  pct="$("$hypr/brightness.sh" get)"
  read -r night mode text < <("$hypr/nightlight.sh" summary)
  if [[ "$text" != unavailable ]]; then
    [[ "$night" == on ]] && items+=("󰖔  Turn night light off") || items+=("󰖔  Turn night light on")
    items+=("󰈸  Warmer" "󰜗  Cooler")
    actions+=("nightlight.sh toggle" "nightlight.sh warmer" "nightlight.sh cooler")
    if [[ "$mode" == manual ]]; then
      items+=("󰥔  Follow the night light schedule")
      actions+=("nightlight.sh auto")
    fi
  fi
  choice="$(menu display "󰃠 $pct%   󰖔 $text" "${items[@]}")" || return 0
  run "${actions[choice]}"
}

power_menu() {
  local mark profile icon label choice items=() actions=()
  while read -r mark profile; do
    case "$profile" in
    power-saver) icon=󰌪 label="Power saver" ;;
    balanced) icon=󰗑 label="Balanced" ;;
    performance) icon=󰓅 label="Performance" ;;
    *) continue ;;
    esac
    [[ "$mark" == active ]] && items+=("●  $icon  $label") || items+=("○  $icon  $label")
    actions+=("$profile")
  done < <(powerprofilesctl list 2>/dev/null | sed -n 's/^\* \([a-z-]*\):$/active \1/p; s/^  \([a-z-]*\):$/inactive \1/p' | tac)
  "$hypr/keepawake.sh" active && items+=("●  󰅶  Block sleep and screen locking") ||
    items+=("○  󰅶  Block sleep and screen locking")
  actions+=(keepawake)
  choice="$(menu power "󰁹 $("$hypr/battery.sh" summary)" "${items[@]}")" || return 0
  if [[ "${actions[choice]}" == keepawake ]]; then
    "$hypr/keepawake.sh" toggle
  else
    powerprofilesctl set "${actions[choice]}"
    notify-send --app-name=osd --urgency=low \
      --hint=string:x-canonical-private-synchronous:osd "${items[choice]#*  }"
  fi
}

notifications_menu() {
  local choice items=()
  "$hypr/dnd.sh" active && items+=("●  󰂛  Do not disturb") || items+=("○  󰂛  Do not disturb")
  items+=("󰅖  Clear all notifications" "󰑐  Show the last notification again")
  choice="$(menu notifications "󰂚 Notifications" "${items[@]}")" || return 0
  case "$choice" in
  0) "$hypr/dnd.sh" toggle ;;
  1) makoctl dismiss --all ;;
  2) makoctl restore ;;
  esac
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
  display) display_menu ;;
  power) power_menu ;;
  notifications) notifications_menu ;;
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
