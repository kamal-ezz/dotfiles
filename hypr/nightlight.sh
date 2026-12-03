#!/usr/bin/env bash
set -u

step=500
warmest=2500
neutral=6000
waybar_signal=8
conf="${XDG_CONFIG_HOME:-$HOME/.config}/hypr/hyprsunset.conf"

sunset() { hyprctl hyprsunset "$@" 2>/dev/null; }
sunset_ok() { [[ "$(sunset "$@")" == ok ]]; }

current() {
  local t
  t="$(sunset temperature)"
  [[ "$t" =~ ^[0-9]+$ ]] || return 1
  printf '%s\n' "$t"
}

night_temperature() {
  local t
  t="$(awk -F= '$1 ~ /^[[:space:]]*temperature[[:space:]]*$/ { gsub(/[[:space:]]/, "", $2); print $2 }' "$conf" 2>/dev/null |
    sort -n | head -n1)"
  [[ "$t" =~ ^[0-9]+$ ]] && ((t < neutral)) || t=4000
  printf '%s\n' "$t"
}

scheduled() {
  sunset profile | awk -v neutral="$neutral" '
    /^Temperature:/ { t = $2 }
    /^Identity:/    { identity = ($2 == "true") }
    END { print (identity || t == "" ? neutral : t) }'
}

refresh_bar() {
  pkill -RTMIN+"$waybar_signal" -u "$(id -u)" -x waybar 2>/dev/null
  return 0
}

osd() {
  local t="$1" text
  ((t >= neutral)) && text="Off" || text="$t K"
  notify-send --app-name=osd --urgency=low \
    --hint=string:x-canonical-private-synchronous:osd \
    "󰖔  Night light  $text"
}

set_temperature() {
  local t="$1"
  if ((t >= neutral)); then
    sunset_ok temperature "$neutral" && sunset_ok identity
  else
    ((t < warmest)) && t="$warmest"
    sunset_ok temperature "$t"
  fi || {
    notify-send --app-name="Night light" "Night light" "hyprsunset is not running"
    exit 1
  }
  refresh_bar
  osd "$t"
}

case "${1:-}" in
toggle)
  t="$(current)" || t="$neutral"
  if ((t < neutral)); then set_temperature "$neutral"; else set_temperature "$(night_temperature)"; fi
  ;;
warmer)
  t="$(current)" || t="$neutral"
  ((t > neutral)) && t="$neutral"
  set_temperature $((t - step))
  ;;
cooler)
  t="$(current)" || t="$neutral"
  set_temperature $((t + step))
  ;;
auto)
  sunset_ok reset || exit 1
  refresh_bar
  osd "$(current || echo "$neutral")"
  ;;
status)
  t="$(current)" || exit 0
  wanted="$(scheduled)"
  if ((t < neutral)); then
    state=on text="$t K"
  else
    state=off text="off"
  fi
  if ((t < neutral || wanted < neutral)) && ((t != wanted)); then
    mode=manual hint="Manual until the next scheduled change\\nRight-click: back to schedule"
  else
    mode=scheduled hint="Following the schedule"
  fi
  printf '{"text": "󰖔", "class": ["%s", "%s"], "tooltip": "Night light: %s\\n%s\\nClick: on/off · Scroll: up cooler, down warmer"}\n' \
    "$state" "$mode" "$text" "$hint"
  ;;
*)
  printf 'Usage: %s toggle|warmer|cooler|auto|status\n' "$0" >&2
  exit 2
  ;;
esac
