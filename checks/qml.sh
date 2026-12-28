#!/usr/bin/env bash
set -euo pipefail

qmllint=/usr/lib/qt6/bin/qmllint
if [[ ! -x "$qmllint" ]]; then
  printf 'qmllint is missing: sudo pacman -S qt6-declarative\n' >&2
  exit 1
fi

tmp=$(mktemp -d -- "${TMPDIR:-/tmp}/qml.XXXXXXXX")
tmp=$(realpath -- "$tmp")
trap 'rm -rf -- "$tmp"' EXIT
cp -- "$(dirname -- "$0")"/../linux/quickshell/*.qml "$tmp"/
cd "$tmp"
for file in *.qml; do
  if grep -q '^pragma Singleton' "$file"; then printf 'singleton '; fi
  printf '%s %s\n' "${file%.qml}" "$file"
done >qmldir

qml=/usr/lib/qt6/qml
cp -R -- "$qml/Quickshell" .
find Quickshell -name '*.qmltypes' -exec sed -i -E \
  '/isTypeOpaque: true; name: "(PopupAnchor|QuickshellScreenInfo|UntypedObjectModel|Margins)"/d' {} +
sed -i '/\/PanelWindow 0.0"/{n;s/isCreatable: false/isCreatable: true/;}' Quickshell/_Window/*.qmltypes
echo 'depends Quickshell' >>Quickshell/Bluetooth/qmldir
sed -i 's/type: "BluetoothAdapter"/type: "qs::bluetooth::BluetoothAdapter"/g' Quickshell/Bluetooth/*.qmltypes
if grep -Fqx 'import Quickshell.Hyprland._Ipc' Quickshell/Hyprland/qmldir; then
  printf '%s\n' 'depends Quickshell' 'typeinfo _Ipc/quickshell-hyprland-ipc.qmltypes' >>Quickshell/Hyprland/qmldir
fi

"$qmllint" --bare -I "$tmp" -I "$qml" --max-warnings 0 "$tmp"/*.qml 2>&1 |
  sed -E 's#^(Warning|Error|Info): .*/([^/]+\.qml:)#\1: linux/quickshell/\2#'
