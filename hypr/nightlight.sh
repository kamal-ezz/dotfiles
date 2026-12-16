#!/usr/bin/env bash
set -u

# Steps are even in mired (1,000,000 / kelvin), not kelvin: 500 K is a big
# change in tint at the warm end and hardly any near neutral.
step=30
warmest=2500
neutral=6000
conf="${XDG_CONFIG_HOME:-$HOME/.config}/hypr/hyprsunset.conf"

sunset() { hyprctl hyprsunset "$@" 2>/dev/null; }
sunset_ok() { [[ "$(sunset "$@")" == ok ]]; }

# The temperature $1 kelvin plus $2 mired (warmer when positive), to 100 K.
shift_mired() {
  local kelvin=$((1000000 / (1000000 / $1 + $2)))
  printf '%s\n' $(((kelvin + 50) / 100 * 100))
}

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
  qs ipc call desktop refresh display >/dev/null 2>&1 || true
}

osd() {
  local t="$1" text
  # The display page sets NO_OSD: it shows the level itself.
  [[ -n "${NO_OSD:-}" ]] && return 0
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
  set_temperature "$(shift_mired "$t" "$step")"
  ;;
cooler)
  t="$(current)" || t="$neutral"
  ((t > neutral)) && t="$neutral"
  set_temperature "$(shift_mired "$t" $((-step)))"
  ;;
set)
  [[ "${2:-}" =~ ^[0-9]+$ ]] || {
    printf 'Usage: %s set <kelvin> (%d or more turns it off)\n' "$0" "$neutral" >&2
    exit 2
  }
  set_temperature "$2"
  ;;
auto)
  sunset_ok reset || exit 1
  refresh_bar
  osd "$(current || echo "$neutral")"
  ;;
summary)
  # For the bar and its display panel (quickshell/): the state, and the range
  # the panel's slider covers. Manual: changed since the last scheduled switch.
  available=true manual=false
  if ! t="$(current)"; then
    available=false t="$neutral"
  elif wanted="$(scheduled)" && ((t < neutral || wanted < neutral)) && ((t != wanted)); then
    manual=true
  fi
  jq -nc --argjson kelvin "$t" --argjson available "$available" --argjson manual "$manual" \
    --argjson warmest "$warmest" --argjson neutral "$neutral" \
    '{on: ($kelvin < $neutral), $kelvin, $available, $manual, $warmest, $neutral}'
  ;;
*)
  printf 'Usage: %s toggle|warmer|cooler|set <kelvin>|auto|summary\n' "$0" >&2
  exit 2
  ;;
esac
