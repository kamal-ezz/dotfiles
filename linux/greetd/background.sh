#!/usr/bin/env bash
set -eu

wallpaper="${XDG_CONFIG_HOME:-$HOME/.config}/hypr/current-wallpaper"
target="${GREETER_WALLPAPER_DIR:-/var/lib/greeter-wallpaper}"
cache="${XDG_CACHE_HOME:-$HOME/.cache}/regreet"
effect=(-resize '2560x1440^' -gravity center -extent 2560x1440
  -blur 0x24 -modulate '60,90' -fill '#04010f' -colorize 12% -quality 92)

[[ -e $wallpaper && -O $target && -w $target ]] || exit 1
mkdir -p -- "$cache"
exec 9>"$cache/background.lock"
flock 9

key="$(sha256sum <"$wallpaper") ${effect[*]}"
[[ -s $target/background.jpg && "$(cat "$cache/background.key" 2>/dev/null)" == "$key" ]] && exit 0

temp="$(mktemp "$target/.background.XXXXXXXX")"
trap 'rm -f -- "$temp"' EXIT
magick "${wallpaper}[0]" "${effect[@]}" "jpg:$temp"
chmod 644 -- "$temp"
mv -f -- "$temp" "$target/background.jpg"
printf '%s\n' "$key" >"$cache/background.key"
