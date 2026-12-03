#!/usr/bin/env bash
set -u

step="${2:-5}"
waybar_signal=9

level() {
  brightnessctl -m | awk -F, '{ printf "%d\n", 100 * ($3 / $5) ^ 0.25 + 0.5 }'
}

refresh_bar() {
  pkill -RTMIN+"$waybar_signal" -u "$(id -u)" -x waybar 2>/dev/null
  return 0
}

osd() {
  local pct
  pct="$(level)"
  notify-send --app-name=osd --urgency=low \
    --hint=string:x-canonical-private-synchronous:osd \
    --hint=int:value:"$pct" \
    "󰃠  Brightness  $pct%"
}

case "${1:-}" in
get)
  level
  ;;
set)
  brightnessctl -q -e4 -n2 set "${2:?percent}%"
  refresh_bar
  osd
  ;;
up | down)
  [[ "$1" == up ]] && sign=+ || sign=-
  brightnessctl -q -e4 -n2 set "$step%$sign"
  refresh_bar
  osd
  ;;
dim)
  read -r current max < <(brightnessctl -m | awk -F, '{ print $3, $5 }')
  target=$((max / 10))
  ((current / 2 < target)) && target=$((current / 2))
  ((target < 1)) && target=1
  brightnessctl -q -s set "$target"
  refresh_bar
  ;;
restore)
  brightnessctl -q -r >/dev/null
  refresh_bar
  ;;
status)
  pct="$(level)"
  read -r night mode text < <("$(dirname -- "$0")/nightlight.sh" summary)
  if [[ "$night" == on ]]; then
    icon=󰖔 class=night
  elif ((pct < 34)); then
    icon=󰃞 class=day
  elif ((pct < 67)); then
    icon=󰃟 class=day
  else
    icon=󰃠 class=day
  fi
  [[ "$mode" == manual ]] && text="$text, until the next scheduled change"
  printf '{"text": "%s", "class": "%s", "tooltip": "Brightness %d%%\\nNight light: %s\\nClick: menu · Scroll: brightness · Right-click: night light"}\n' \
    "$icon" "$class" "$pct" "$text"
  ;;
*)
  printf 'Usage: %s get|set <percent>|up|down [step]|dim|restore|status\n' "$0" >&2
  exit 2
  ;;
esac
