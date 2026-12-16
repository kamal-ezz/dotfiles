#!/usr/bin/env bash
set -euo pipefail
[[ $2 =~ ^[0-9]+$ ]] || exit 1
case "$1" in
copy)
  item=$(mktemp "${XDG_RUNTIME_DIR:?}/clipboard.XXXXXXXX")
  trap 'rm -f "$item"' EXIT
  cliphist decode "$2" >"$item"
  [[ -s $item ]] && wl-copy <"$item"
  ;;
delete) printf '%s\t' "$2" | cliphist delete ;;
thumbnail) cliphist decode "$2" | magick - -thumbnail 128x128 png:- | base64 -w0 ;;
esac
