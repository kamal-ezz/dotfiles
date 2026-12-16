#!/usr/bin/env bash
set -u

# The keyboard backlight. Fn+Space changes it too, in the firmware.
leds=(/sys/class/leds/*::kbd_backlight)
led="${leds[0]}"
[[ -e "$led/brightness" ]] || {
  printf '%s: no keyboard backlight\n' "$0" >&2
  exit 1
}
read -r level <"$led/brightness"
read -r max <"$led/max_brightness"

# Level names, for the OSD and the bar's display panel (which shows a button
# for each). With more levels there are none: a percentage, and a slider.
names=()
case "$max" in
1) names=(Off On) ;;
2) names=(Off Low High) ;;
3) names=(Off Low Medium High) ;;
esac

name() {
  if ((${#names[@]})); then
    echo "${names[$1]}"
  elif (($1 == 0)); then
    echo Off
  else
    echo "$((100 * $1 / max))%"
  fi
}

osd() {
  local icon=󰌌
  # The display page sets NO_OSD: it shows the level itself.
  [[ -n "${NO_OSD:-}" ]] && return 0
  ((level == 0)) && icon=󰌐
  notify-send --app-name=osd --urgency=low \
    --hint=string:x-canonical-private-synchronous:osd \
    --hint=int:value:"$((100 * level / max))" \
    "$icon  Keyboard light  $(name "$level")"
}

set_level() {
  level="$1"
  ((level < 0)) && level=0
  ((level > max)) && level="$max"
  brightnessctl -q -d "${led##*/}" set "$level" || exit 1
  osd
}

case "${1:-}" in
get)
  jq -nc --argjson level "$level" --argjson max "$max" '{$level, $max, names: $ARGS.positional}' --args "${names[@]}"
  ;;
set)
  [[ "${2:-}" =~ ^[0-9]+$ ]] || {
    printf 'Usage: %s set <level> (0 to %d)\n' "$0" "$max" >&2
    exit 2
  }
  set_level "$2"
  ;;
up)
  set_level $((level + 1))
  ;;
down)
  set_level $((level - 1))
  ;;
cycle)
  set_level $(((level + 1) % (max + 1)))
  ;;
*)
  printf 'Usage: %s get|set <level>|up|down|cycle\n' "$0" >&2
  exit 2
  ;;
esac
