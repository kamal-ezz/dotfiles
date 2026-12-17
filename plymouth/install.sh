#!/usr/bin/env bash
# This machine boots a Linux UKI with the busybox encrypt hook.
set -euo pipefail

prepare() {
  local conf="$1" cmd="$2" out="$3"
  grep -Eq '^HOOKS=\(.*\budev\b.*\bkms\b.*\bencrypt\b.*\bfilesystems\b.*\)$' "$conf" ||
    { echo "Expected a single HOOKS line with udev, kms and encrypt." >&2; return 1; }
  grep -Eq '(^| )cryptdevice=' "$cmd" && [[ $(grep -c '[^[:space:]]' "$cmd") == 1 ]] ||
    { echo "Expected the LUKS boot arguments in /etc/kernel/cmdline." >&2; return 1; }
  sed -E '/^HOOKS=/{ /\bplymouth\b/!s/\bencrypt\b/plymouth encrypt/; }' "$conf" > "$out/mkinitcpio.conf"
  grep -Eq '^HOOKS=.*\bplymouth\b.*\bencrypt\b' "$out/mkinitcpio.conf" || return 1
  local line flag
  line=$(cat "$cmd")
  for flag in quiet splash; do
    [[ " $line " == *" $flag "* ]] || line+=" $flag"
  done
  printf '%s\n' "$line" > "$out/cmdline"
}

install_theme() (
  local theme="$1" stage backup path
  local image=/boot/initramfs-linux.img uki=/boot/EFI/Linux/arch-linux.efi
  local dest=/usr/share/plymouth/themes/mocha
  local -a files
  stage=$(mktemp -d)
  trap 'rm -r -- "$stage"' EXIT
  for path in "$theme"/{arch.png,field.png,dot.png,mocha.plymouth,mocha.script}; do
    [[ -s "$path" ]] || { echo "Missing theme file: $path" >&2; exit 1; }
  done

  snapshot_boot() {
    mountpoint -q /boot && [[ -s "$image" && -s "$uki" ]] &&
      grep -Fxq "default_uki=\"$uki\"" /etc/mkinitcpio.d/linux.preset &&
      grep -Fxq "default_image=\"$image\"" /etc/mkinitcpio.d/linux.preset ||
      { echo "Expected the mounted Arch Linux /boot and linux UKI preset." >&2; exit 1; }
    prepare /etc/mkinitcpio.conf /etc/kernel/cmdline "$stage"
    files=(/etc/mkinitcpio.conf /etc/kernel/cmdline "$image" "$uki")
    if [[ -f /etc/plymouth/plymouthd.conf ]]; then files+=(/etc/plymouth/plymouthd.conf); fi
    if [[ -d "$dest" ]]; then files+=("$dest"); fi
    mkdir -p /var/backups
    backup=$(mktemp -d /var/backups/mocha.XXXXXXXX)
    cp -a --parents "${files[@]}" "$backup/"
    echo "Boot backup in $backup"
  }

  snapshot_boot
  if ! pacman -Qq plymouth >/dev/null 2>&1; then
    pacman -Syu --needed plymouth
    # A kernel upgrade can replace both images. Roll back theme changes
    # against the newly installed kernel while retaining the original backup.
    snapshot_boot
  fi

  restore() {
    trap - ERR INT TERM
    echo "Rebuild failed. Restoring files from $backup" >&2
    for path in "${files[@]}"; do
      if [[ -d "$path" ]]; then cp -a "$backup$path/." "$path/"
      else cp "$backup$path" "$path"; fi
    done
    exit 1
  }
  trap restore ERR INT TERM
  install -Dm644 -t "$dest" "$theme"/{arch.png,field.png,dot.png,mocha.plymouth,mocha.script}
  cat "$stage/mkinitcpio.conf" > /etc/mkinitcpio.conf
  cat "$stage/cmdline" > /etc/kernel/cmdline
  plymouth-set-default-theme mocha
  mkinitcpio -p linux
  lsinitcpio "$uki" > "$stage/contents"
  grep -Fq 'plymouth/themes/mocha/mocha.script' "$stage/contents"
  grep -Fq 'hooks/encrypt' "$stage/contents"
  trap - ERR INT TERM
  echo "Mocha is ready for the next boot."
)

if [[ ${BASH_SOURCE[0]} == "$0" ]]; then
  install_theme "$(dirname -- "$0")/mocha"
fi
