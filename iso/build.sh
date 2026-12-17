#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
repo=$PWD
if (( EUID == 0 )); then
  echo "Run as a regular user. makepkg and mkarchiso handle privileges separately." >&2
  exit 1
fi
case ${1:-} in
  --check) check=true ;;
  '') check=false ;;
  *) echo "Usage: ./iso/build.sh [--check]" >&2; exit 2 ;;
esac

if ! $check; then
  sudo pacman -Syu --needed archiso base-devel git grub imagemagick python-yaml unzip
fi

# Keep the local repository readable by pacman's sandbox, but build sources private.
stage=$(mktemp -d /var/tmp/arch-live.XXXXXXXX)
trap 'rm -r -- "$stage"' EXIT
profile="$stage/profile"
if $check; then
  iso/profile.sh "$profile" --offline-check
else
  iso/profile.sh "$profile"
fi
python3 iso/check.py "$profile"
if $check; then exit 0; fi
for tool in makepkg repo-add mkarchiso grub-mkstandalone; do
  command -v "$tool" >/dev/null || { echo "Missing $tool (see iso/README.md)" >&2; exit 1; }
done
mkdir "$stage/packages"
mkdir -m 700 "$stage/sources"
# Keep stdin available for makepkg and pacman confirmation prompts.
while read -r -u 3 name revision; do
  (
    cd "$stage/sources"
    git clone "https://aur.archlinux.org/$name.git"
    cd "$name"
    git checkout --detach "$revision"
    # Install build dependencies only. Packages go into the ISO repository.
    PKGDEST="$stage/packages" makepkg --syncdeps --clean
  )
done 3< iso/aur.lock
repo-add "$stage/packages/live.db.tar.gz" "$stage/packages/"*.pkg.tar.zst
chmod 711 "$stage"
chmod 755 "$stage/packages"
chmod 644 "$stage/packages/"*.zst "$stage/packages/live.db.tar.gz"
cat >> "$profile/pacman.conf" <<PACMAN

[live]
SigLevel = Optional TrustAll
Server = file://$stage/packages
PACMAN
output="$repo/out"
mkdir -p "$output"
work=$(mktemp -d /var/tmp/archiso-work.XXXXXXXX)
echo "Archiso work directory: $work"
mkarchiso -v -w "$work" -o "$output" "$profile"
echo "ISO in $output. After checking mounts, remove the build directory with rm -r -- $work"
