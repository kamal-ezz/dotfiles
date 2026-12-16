#!/usr/bin/env bash
# Lints quickshell/ with qmllint, in a copy with a qmldir that declares the
# singletons (Quickshell finds them by their pragma; qmllint needs the qmldir).
set -euo pipefail

# Arch keeps Qt 6's qmllint off PATH.
qmllint=/usr/lib/qt6/bin/qmllint
if [[ ! -x "$qmllint" ]]; then
  printf 'qmllint is missing: sudo pacman -S qt6-declarative\n' >&2
  exit 1
fi

tmp=$(mktemp -d -- "${TMPDIR:-/tmp}/qml.XXXXXXXX")
tmp=$(realpath -- "$tmp")
trap 'rm -rf -- "$tmp"' EXIT
cp -- "$(dirname -- "$0")"/quickshell/*.qml "$tmp"/
cd "$tmp"
for file in *.qml; do
  if grep -q '^pragma Singleton' "$file"; then printf 'singleton '; fi
  printf '%s %s\n' "${file%.qml}" "$file"
done >qmldir

# Qt 6.12 and Quickshell 0.3 on Arch. Work on a private copy of the
# tooling metadata so the shell and the system modules are never modified.
qml=/usr/lib/qt6/qml
cp -R -- "$qml/Quickshell" .
# Opaque forward declarations shadow the full definitions in Quickshell.
find Quickshell -name '*.qmltypes' -exec sed -i -E \
  '/isTypeOpaque: true; name: "(PopupAnchor|QuickshellScreenInfo|UntypedObjectModel|Margins)"/d' {} +
# PanelWindow is instantiated by Quickshell's platform plugin.
sed -i '/\/PanelWindow 0.0"/{n;s/isCreatable: false/isCreatable: true/;}' Quickshell/_Window/*.qmltypes
# Bluetooth uses the core object model and omits its own C++ namespace.
echo 'depends Quickshell' >>Quickshell/Bluetooth/qmldir
sed -i 's/type: "BluetoothAdapter"/type: "qs::bluetooth::BluetoothAdapter"/g' Quickshell/Bluetooth/*.qmltypes
# qmllint misses the Hyprland singleton re-exported from _Ipc.
if grep -Fqx 'import Quickshell.Hyprland._Ipc' Quickshell/Hyprland/qmldir; then
  printf '%s\n' 'depends Quickshell' 'typeinfo _Ipc/quickshell-hyprland-ipc.qmltypes' >>Quickshell/Hyprland/qmldir
fi

# Absolute paths let Qt match the singleton declarations in qmldir.
# pipefail preserves the linter's exit status even on an internal error.
"$qmllint" --bare -I "$tmp" -I "$qml" --max-warnings 0 "$tmp"/*.qml 2>&1 |
  sed -E 's#^(Warning|Error|Info): .*/([^/]+\.qml:)#\1: quickshell/\2#'
