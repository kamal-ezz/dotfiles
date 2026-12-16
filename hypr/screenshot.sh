#!/usr/bin/env bash
set -euo pipefail

mode="${1:-}"
dir="$HOME/Pictures/Screenshots"
args=()

case "$mode" in
area)
  if ! geometry="$(slurp -b '#1e1e2e88' -c '#89b4fa' -s '#89b4fa22' -w 2)"; then
    exit 0
  fi
  args=(-g "$geometry")
  ;;
full)
  ;;
*)
  printf 'Usage: %s area|full\n' "$0" >&2
  exit 2
  ;;
esac

mkdir -p -- "$dir"
file=$(mktemp -- "$dir/$(date +%Y-%m-%d_%H-%M-%S)-XXXXXX.png")
trap 'rm -f -- "$file"' EXIT
grim "${args[@]}" "$file"
trap - EXIT

wl-copy --type image/png <"$file"
notify-send --app-name=Screenshot --icon="$file" "Screenshot saved" "${file##*/} · copied to clipboard"
