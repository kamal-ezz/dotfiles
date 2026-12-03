#!/usr/bin/env bash
set -u

unit=keep-awake
waybar_signal=11

active() { systemctl --user is-active --quiet "$unit"; }

case "${1:-}" in
toggle)
  if active; then
    systemctl --user stop "$unit"
    text="󰾪  Sleep and screen locking allowed"
  else
    systemd-run --user --quiet --unit="$unit" \
      systemd-inhibit --what=idle:sleep --who="Keep awake" --why="Blocked from the bar" sleep infinity
    text="󰅶  Sleep and screen locking blocked"
  fi
  pkill -RTMIN+"$waybar_signal" -u "$(id -u)" -x waybar 2>/dev/null
  notify-send --app-name=osd --urgency=low \
    --hint=string:x-canonical-private-synchronous:osd "$text"
  ;;
active)
  active
  ;;
status)
  if active; then
    printf '{"text": "󰅶", "tooltip": "Sleep and screen locking blocked\\nClick: allow"}\n'
  fi
  ;;
*)
  printf 'Usage: %s toggle|active|status\n' "$0" >&2
  exit 2
  ;;
esac
