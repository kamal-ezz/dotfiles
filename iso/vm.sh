#!/usr/bin/env bash
# Only attach the dedicated test image and (optionally) the live ISO.
set -euo pipefail
cd "$(dirname "$0")/.."
firmware=/usr/share/edk2/x64
disk=out/vm/disk.qcow2
vars=out/vm/OVMF_VARS.fd
media=()
for tool in qemu-system-x86_64 qemu-img; do
  command -v "$tool" >/dev/null || { echo "Install qemu-desktop and edk2-ovmf." >&2; exit 1; }
done
case ${1:-} in
  live)
    iso=${2:?Specify the ISO path}
    [[ -f "$iso" && "$iso" == *.iso && ! -L "$iso" ]]
    mkdir -p out/vm
    [[ -e "$disk" ]] || qemu-img create -f qcow2 "$disk" 64G
    [[ -e "$vars" ]] || cp "$firmware/OVMF_VARS.4m.fd" "$vars"
    media=(-cdrom "$iso" -boot once=d)
    ;;
  installed) ;;
  *) echo 'Usage: ./iso/vm.sh live out/<file>.iso | ./iso/vm.sh installed' >&2; exit 2 ;;
esac
[[ -f $disk && ! -L $disk && -f $vars && ! -L $vars ]] || exit 1
exec qemu-system-x86_64 -machine q35,accel=kvm -cpu host -m 8192 -smp 4 \
  -drive "if=pflash,format=raw,readonly=on,file=$firmware/OVMF_CODE.4m.fd" \
  -drive "if=pflash,format=raw,file=$vars" \
  -drive "file=$disk,format=qcow2,if=virtio" \
  -device virtio-vga-gl -display gtk,gl=on -nic none "${media[@]}"
