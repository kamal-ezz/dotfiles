#!/usr/bin/env bash
set -u

mode=do-not-disturb
waybar_signal=10

active() { makoctl mode | grep -qx "$mode"; }

case "${1:-}" in
toggle)
  makoctl mode -t "$mode" >/dev/null
  pkill -RTMIN+"$waybar_signal" -u "$(id -u)" -x waybar 2>/dev/null
  if active; then
    text="󰂛  Do not disturb on"
  else
    text="󰂚  Notifications on"
  fi
  notify-send --app-name=osd --urgency=low \
    --hint=string:x-canonical-private-synchronous:osd "$text"
  ;;
active)
  active
  ;;
status)
  if active; then
    printf '{"text": "󰂛", "class": "on", "tooltip": "Do not disturb is on\\nOnly critical alerts show\\nClick: menu · Right-click: turn off"}\n'
  else
    printf '{"text": "󰂚", "class": "off", "tooltip": "Notifications\\nClick: menu · Right-click: do not disturb"}\n'
  fi
  ;;
*)
  printf 'Usage: %s toggle|active|status\n' "$0" >&2
  exit 2
  ;;
esac
