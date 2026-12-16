#!/usr/bin/env bash
# Log out and suspend, for Super+M (binds.lua) and the bar's power panel.
set -u

case "${1:-}" in
logout)
  # hyprshutdown, when installed, closes the apps gracefully first.
  if command -v hyprshutdown >/dev/null; then
    exec hyprshutdown
  fi
  # UWSM stops the session's services before Hyprland. If Hyprland exits first,
  # they lose their display, fail, and fumon reports them at the next login.
  if uwsm check is-active; then
    exec uwsm stop
  fi
  exec hyprctl dispatch 'hl.dsp.exit()'
  ;;
suspend)
  # Keeping awake (the bar's cup) ends with a suspend.
  "$(dirname -- "$0")/keepawake.sh" off
  exec systemctl suspend
  ;;
*)
  printf 'Usage: %s logout|suspend\n' "$0" >&2
  exit 2
  ;;
esac
