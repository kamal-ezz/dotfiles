#!/usr/bin/env bash
set -u

exec 9>"${XDG_RUNTIME_DIR:-/run/user/$UID}/lock-screen.lock" || exit 1
flock -n 9 || exit 0

QS_DISABLE_CRASH_HANDLER=1 qs -p "$HOME/.config/quickshell/lock" 9>&-
(($? == 42)) && exit 0
exec hyprlock --no-fade-in
