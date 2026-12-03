#!/usr/bin/env bash
set -euo pipefail

mode="${1:-}"
dir="$HOME/Pictures/Screenshots"
file="$dir/$(date +%Y-%m-%d_%H-%M-%S).png"

mkdir -p -- "$dir"

case "$mode" in
area)
  if ! geometry="$(slurp -b '#1e1e2e88' -c '#89b4fa' -s '#89b4fa22' -w 2)"; then
    exit 0
  fi
  grim -g "$geometry" "$file"
  ;;
full)
  grim "$file"
  ;;
*)
  printf 'Usage: %s area|full\n' "$0" >&2
  exit 2
  ;;
esac

wl-copy --type image/png <"$file"
notify-send --app-name=Screenshot --icon="$file" "Screenshot saved" "${file##*/} · copied to clipboard"
