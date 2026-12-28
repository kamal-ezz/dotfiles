#!/bin/sh
. /etc/os-release
read -r host </proc/sys/kernel/hostname
while read -r id symbol name _; do
  [ "$id" = "$ID" ] || [ "$id" = other ] && break
done <~/.config/dotfiles/logos/logos.txt

blue='\033[1;38;2;124;155;255m' text='\033[0;38;2;226;224;250m' purple='\033[35m'
printf "$blue%s  %-8s  $text%s$purple @ $text%s\033[0m\n" "$symbol" "${name:-${NAME:-Linux}}" "$USER" "$host"
