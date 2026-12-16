#!/usr/bin/env bash
set -u

step="${2:-5}"
# Percent-to-level curve: level = percent^curve. The panel never goes fully
# dark, so its lowest levels all look alike: with 4 the bottom ~30% of the
# range did nothing visible; 1.5 makes every step count.
curve=1.5

level() {
  brightnessctl -m | awk -F, -v e="$curve" '{ printf "%d\n", 100 * ($3 / $5) ^ (1 / e) + 0.5 }'
}

refresh_bar() {
  qs ipc call desktop refresh display >/dev/null 2>&1 || true
}

osd() {
  local pct
  # The display page sets NO_OSD: it shows the level itself.
  [[ -n "${NO_OSD:-}" ]] && return 0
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
  brightnessctl -q -e"$curve" -n2 set "${2:?percent}%"
  refresh_bar
  osd
  ;;
up | down)
  [[ "$1" == up ]] && sign=+ || sign=-
  brightnessctl -q -e"$curve" -n2 set "$step%$sign"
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
*)
  printf 'Usage: %s get|set <percent>|up|down [step]|dim|restore\n' "$0" >&2
  exit 2
  ;;
esac
