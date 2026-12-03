#!/usr/bin/env bash
set -u

low=20
critical=10
empty=5
state="${XDG_RUNTIME_DIR:-/tmp}/battery-indicator"

discharging_icons=(󰂎 󰁺 󰁻 󰁼 󰁽 󰁾 󰁿 󰂀 󰂁 󰂂 󰁹)
charging_icons=(󰢟 󰢜 󰂆 󰂇 󰂈 󰢝 󰂉 󰢞 󰂊 󰂋 󰂅)

bat="" ac=0
for supply in /sys/class/power_supply/*; do
  case "$(<"$supply/type")" in
  Battery) [[ -n "$bat" ]] || bat="$supply" ;;
  Mains) [[ "$(<"$supply/online")" == 1 ]] && ac=1 ;;
  esac
done
[[ -n "$bat" ]] || exit 0
capacity="$(<"$bat/capacity")"
status="$(<"$bat/status")"

icon() {
  local i=$(((capacity + 5) / 10))
  if [[ "${1:-$status}" == Charging ]]; then
    printf '%s' "${charging_icons[i]}"
  else
    printf '%s' "${discharging_icons[i]}"
  fi
}

time_left() {
  local energy power minutes
  energy="$(cat "$bat/energy_now" 2>/dev/null)" || return
  power="$(cat "$bat/power_now" 2>/dev/null)" || return
  ((power > 0)) || return
  minutes=$((energy * 60 / power))
  printf ' · about %d h %02d min left' $((minutes / 60)) $((minutes % 60))
}

level() {
  if ((ac)); then
    echo 0
  elif ((capacity <= empty)); then
    echo 3
  elif ((capacity <= critical)); then
    echo 2
  elif ((capacity <= low)); then
    echo 1
  else
    echo 0
  fi
}

warn() {
  local summary urgency=critical body
  body="$capacity%$(time_left)"
  case "$1" in
  1) summary="Battery low" urgency=normal body="$body. Plug in soon." ;;
  2) summary="Battery critical" body="$body. Plug in now." ;;
  3) summary="Battery almost empty" body="$body. Save your work." ;;
  esac
  notify-send --print-id --app-name=Battery --urgency="$urgency" \
    --hint=string:x-canonical-private-synchronous:battery \
    --hint=int:value:"$capacity" \
    "$(icon Discharging)  $summary" "$body"
}

popup() {
  notify-send --app-name=osd --urgency=low \
    --hint=string:x-canonical-private-synchronous:osd \
    --hint=int:value:"$capacity" \
    "$(icon "$2")  $1  $capacity%"
}

case "${1:-update}" in
summary)
  if [[ "$status" == Charging ]]; then
    printf '%s%% · charging\n' "$capacity"
  elif ((ac)); then
    printf '%s%% · plugged in\n' "$capacity"
  else
    printf '%s%%%s\n' "$capacity" "$(time_left)"
  fi
  ;;
label)
  if ((ac)); then
    color=a6e3a1
  elif ((capacity <= critical)); then
    color=f38ba8
  elif ((capacity <= low)); then
    color=f9e2af
  else
    color=a6adc8
  fi
  printf '<span foreground="#%s">%s  %s%%</span>\n' "$color" "$(icon)" "$capacity"
  ;;
update)
  exec 9>"$state.lock"
  flock 9
  now="$(level)"
  if ! read -r prev_ac prev_level warning_id 2>/dev/null <"$state"; then
    prev_ac="$ac" prev_level=0 warning_id=""
  fi

  if ((ac && ! prev_ac)); then
    [[ -n "$warning_id" ]] && makoctl dismiss -n "$warning_id" 2>/dev/null
    warning_id=""
    popup "Plugged in" Charging
  elif ((! ac && prev_ac && now == 0)); then
    popup "On battery" Discharging
  fi
  if ((now > prev_level)); then
    warning_id="$(warn "$now")"
  fi

  printf '%s %s %s\n' "$ac" "$now" "$warning_id" >"$state"
  ;;
*)
  printf 'Usage: %s [update|label|summary]\n' "$0" >&2
  exit 2
  ;;
esac
