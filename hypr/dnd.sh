#!/usr/bin/env bash
set -u

mode=do-not-disturb
auto=fullscreen-dnd

active() { makoctl mode | grep -qx "$mode"; }

case "${1:-}" in
fullscreen-on)
  # Only claim DND if this fullscreen session turned it on.
  active && exit 0
  makoctl mode -a "$mode" -a "$auto" >/dev/null || exit 1
  qs ipc call desktop refresh dnd >/dev/null 2>&1 || true
  ;;
fullscreen-off)
  makoctl mode | grep -qx "$auto" || exit 0
  makoctl mode -r "$mode" -r "$auto" >/dev/null || exit 1
  qs ipc call desktop refresh dnd >/dev/null 2>&1 || true
  ;;
toggle)
  makoctl mode -r "$auto" -t "$mode" >/dev/null || exit 1
  qs ipc call desktop refresh dnd >/dev/null 2>&1 || true
  # The notification center sets NO_OSD: it shows the change itself.
  [[ -n "${NO_OSD:-}" ]] && exit 0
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
*)
  printf 'Usage: %s toggle|active|fullscreen-on|fullscreen-off\n' "$0" >&2
  exit 2
  ;;
esac
