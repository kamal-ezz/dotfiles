#!/usr/bin/env bash
set -u

case "${1:-}" in
logout)
  if command -v hyprshutdown >/dev/null; then
    exec hyprshutdown
  fi
  # UWSM has to stop the services before Hyprland exits, or they fail.
  if uwsm check is-active; then
    exec uwsm stop
  fi
  exec hyprctl dispatch 'hl.dsp.exit()'
  ;;
suspend)
  "$(dirname -- "$0")/keepawake.sh" off
  exec systemctl suspend
  ;;
*)
  printf 'Usage: %s logout|suspend\n' "$0" >&2
  exit 2
  ;;
esac
