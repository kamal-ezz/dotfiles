#!/usr/bin/env bash
set -u

sink=@DEFAULT_AUDIO_SINK@
source=@DEFAULT_AUDIO_SOURCE@

osd() {
  notify-send --app-name=osd --urgency=low \
    --hint=string:x-canonical-private-synchronous:osd \
    "$@"
}

read_volume() {
  local line
  line="$(wpctl get-volume "$1")" || return 1
  awk '{ printf "%d", $2 * 100 + 0.5 }' <<<"$line"
  [[ "$line" == *MUTED* ]] && printf ' muted'
  printf '\n'
}

show_output() {
  local pct muted icon
  read -r pct muted < <(read_volume "$sink") || return
  if [[ -n "$muted" ]]; then
    osd --hint=int:value:"$pct" "󰝟  Muted  $pct%"
    return
  fi
  if ((pct >= 66)); then
    icon=󰕾
  elif ((pct >= 33)); then
    icon=󰖀
  else
    icon=󰕿
  fi
  osd --hint=int:value:"$pct" "$icon  Volume  $pct%"
}

show_input() {
  if [[ "$(wpctl get-volume "$source")" == *MUTED* ]]; then
    osd "󰍭  Microphone off"
  else
    osd "󰍬  Microphone on"
  fi
}

case "${1:-}" in
up)
  wpctl set-mute "$sink" 0
  wpctl set-volume -l 1 "$sink" "${2:-5}%+"
  show_output
  ;;
down)
  wpctl set-volume "$sink" "${2:-5}%-"
  show_output
  ;;
mute)
  wpctl set-mute "$sink" toggle
  show_output
  ;;
mic-mute)
  wpctl set-mute "$source" toggle
  show_input
  ;;
*)
  printf 'Usage: %s up|down [step]|mute|mic-mute\n' "$0" >&2
  exit 2
  ;;
esac
