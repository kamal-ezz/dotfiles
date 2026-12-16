#!/usr/bin/env bash
set -u

unit=keep-awake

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
  qs ipc call desktop refresh keepawake >/dev/null 2>&1 || true
  notify-send --app-name=osd --urgency=low \
    --hint=string:x-canonical-private-synchronous:osd "$text"
  ;;
off)
  # From hypr/battery.sh when the battery runs low, and the power panel's
  # Suspend: quietly, as the bar's cup shows it. Fails if it wasn't on.
  active || exit 1
  systemctl --user stop "$unit"
  qs ipc call desktop refresh keepawake >/dev/null 2>&1 || true
  exit 0
  ;;
active)
  active
  ;;
status)
  if active; then echo on; else echo off; fi
  ;;
*)
  printf 'Usage: %s toggle|off|active|status\n' "$0" >&2
  exit 2
  ;;
esac
