#!/usr/bin/env bash
set -u

low=20
critical=10
empty=5
state="${XDG_RUNTIME_DIR:-/run/user/$UID}/battery-indicator"

# A sideways battery in steps, and a bolt while charging. The bar reads these
# and the levels above from `battery.sh scale`.
icons=(    )
bolt=

# The bar needs the thresholds even before a battery is detected.
if [[ ${1:-} == scale ]]; then
  jq -nc --argjson low "$low" --argjson critical "$critical" --arg bolt "$bolt" \
    '{$low, $critical, $bolt, icons: $ARGS.positional}' --args "${icons[@]}"
  exit $?
fi

bat="" ac=0
for supply in /sys/class/power_supply/*; do
  [[ -r "$supply/type" ]] || continue
  case "$(<"$supply/type")" in
  Battery)
    [[ -r "$supply/capacity" && -r "$supply/status" ]] || continue
    [[ ! -r "$supply/scope" || $(<"$supply/scope") != Device ]] || continue
    [[ -n "$bat" ]] || bat="$supply"
    ;;
  Mains) [[ "$(<"$supply/online")" == 1 ]] && ac=1 ;;
  esac
done
[[ -n "$bat" ]] || exit 0
capacity="$(<"$bat/capacity")"
status="$(<"$bat/status")"

icon() {
  local i=$((capacity * ${#icons[@]} / 100))
  ((i >= ${#icons[@]})) && i=$((${#icons[@]} - 1))
  if [[ "${1:-$status}" == Charging ]]; then
    printf '%s %s' "$bolt" "${icons[i]}"
  else
    printf '%s' "${icons[i]}"
  fi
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
  local summary urgency=critical advice
  case "$1" in
  1) summary="Battery low" urgency=normal advice="Plug in soon." ;;
  2) summary="Battery critical" advice="Plug in now." ;;
  3) summary="Battery almost empty" advice="Save your work." ;;
  esac
  # Keeping awake (the bar's coffee cup) would run the battery down to empty:
  # each warning turns it off, which the cup shows.
  "$(dirname -- "$0")/keepawake.sh" off
  # No progress value: mako would draw it as a bar, and the warning would look
  # like the volume pop-up. The percentage is in the text.
  notify-send --print-id --app-name=Battery --urgency="$urgency" \
    --hint=string:x-canonical-private-synchronous:battery \
    "$(icon Discharging)  $summary" "$capacity% · $advice"
}

# Plugged in or out. No progress value either, for the same reason as warn().
# The category gives each its own width in mako/config, to fit the text.
popup() {
  notify-send --app-name=osd --urgency=low --category="$3" \
    --hint=string:x-canonical-private-synchronous:osd \
    "$(icon "$2")  $1"
}

case "${1:-update}" in
label)
  if ((ac)); then
    color=a6e3a1
  elif ((capacity <= critical)); then
    color=f38ba8
  elif ((capacity <= low)); then
    color=f9e2af
  else
    color=bac2de
  fi
  printf '<span foreground="#%s">%s  %s%%</span>\n' "$color" "$(icon)" "$capacity"
  ;;
update)
  exec 9>"$state.lock" || exit 1
  flock 9 || exit 1
  now="$(level)"
  if ! read -r prev_ac prev_level warning_id 2>/dev/null <"$state"; then
    prev_ac="$ac" prev_level=0 warning_id=""
  fi

  if ((ac && ! prev_ac)); then
    [[ -n "$warning_id" ]] && makoctl dismiss -n "$warning_id" 2>/dev/null
    warning_id=""
    popup "Plugged in" Charging plugged-in
  elif ((! ac && prev_ac && now == 0)); then
    popup "On battery" Discharging on-battery
  fi
  if ((now > prev_level)); then
    warning_id="$(warn "$now")"
  fi

  printf '%s %s %s\n' "$ac" "$now" "$warning_id" >"$state"
  ;;
*)
  printf 'Usage: %s [update|label|scale]\n' "$0" >&2
  exit 2
  ;;
esac
