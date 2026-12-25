#!/usr/bin/env bash
set -eu
dir="$HOME/.config/hypr"
current="$dir/current-wallpaper"
if [[ $# == 0 ]]; then
  pictures=$(xdg-user-dir PICTURES)
  {
    find -H "$pictures/Wallpapers" -type f -print0 2>/dev/null | sort -zfi
    find "$pictures" -maxdepth 1 -type f -print0 | sort -zfi
  } | while IFS= read -r -d '' path; do
    [[ -f $path && ${path,,} =~ \.(png|jpg|jpeg|webp)$ ]] || continue
    realpath -z "$path"
  done | jq -Rs --arg current "$(realpath -m "$current")" '{
    current: $current,
    files: (split("\u0000") | map(select(length > 0)) | reduce .[] as $p ([]; if index($p) then . else . + [$p] end))
  }'
  exit
fi
[[ -f $1 && (! -e $current || -L $current) ]] || exit 1
temp=$(mktemp -d "$dir/.scene.XXXXXXXX")
trap 'rm -f "$temp/next"; rmdir "$temp"' EXIT
ln -s "$(realpath --relative-to="$dir" "$1")" "$temp/next"
hyprctl hyprpaper wallpaper ",$1,cover"
mv -Tf "$temp/next" "$current"
setsid -f "$(dirname "$(realpath "$0")")/../greetd/background.sh" >/dev/null 2>&1 || true
