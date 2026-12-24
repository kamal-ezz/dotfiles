#!/usr/bin/env bash
# Generate the profile in a new directory. Never copy a real user home.
set -euo pipefail
repo=$(cd "$(dirname "$0")/.." && pwd)
profile=$(realpath -m "${1:?provide an empty profile directory}")
base=${ARCHISO_BASE:-/usr/share/archiso/configs/baseline}
[[ -f "$base/profiledef.sh" ]] || { echo "Install archiso first." >&2; exit 1; }
mkdir "$profile"
cd "$repo"
root="$profile/airootfs"
skel="$root/etc/skel"
mkdir -p "$skel" "$root/root/image" "$root/etc/mkinitcpio.conf.d"
cp -r "$base/grub" "$base/pacman.conf" "$base/profiledef.sh" "$profile/"
# Skip systemd first-boot questions only on the live medium.
sed -i '/vmlinuz-linux .*archisobasedir=/s/$/ systemd.mask=systemd-firstboot.service/' "$profile"/grub/*.cfg
sed -i '/^#\[multilib\]$/,+1s/^#//' "$profile/pacman.conf"
cat >> "$profile/profiledef.sh" <<'PROFILE'
iso_name="archlinux-hyprland"
iso_publisher="Local build"
iso_application="Arch Linux live desktop"
bootmodes=('uefi.grub')
airootfs_image_type="squashfs"
airootfs_image_tool_options=(-comp zstd -b 1M -Xcompression-level 10)
unset 'file_permissions[/etc/shadow]'
file_permissions[/root]="0:0:750"
PROFILE
cat > "$root/etc/mkinitcpio.conf.d/archiso.conf" <<'HOOKS'
HOOKS=(base udev microcode modconf archiso block filesystems keyboard)
HOOKS
echo 'LANG=en_US.UTF-8' > "$root/etc/locale.conf"
install -Dm644 iso/90-arch-desktop.gschema.override "$root/usr/share/glib-2.0/schemas/90-arch-desktop.gschema.override"
install -Dm755 iso/customize.sh "$root/root/customize_airootfs.sh"
install -Dm755 iso/start-installer "$root/usr/local/bin/start-installer"
install -Dm755 -t "$root/usr/local/lib" iso/{arch-live,prepare-target}
install -Dm644 iso/live.conf "$root/etc/systemd/system/greetd.service.d/live.conf"
install -Dm644 iso/arch-install.desktop "$root/usr/share/applications/arch-install.desktop"
cp -r iso/calamares "$root/root/image/"
install -Dm644 -t "$root/root/image/greetd" greetd/{config.toml,hidden-session.desktop,pam,regreet.css,regreet.toml,sway.conf}
install -Dm644 -t "$root/root/image/mocha" plymouth/mocha/{arch.png,field.png,dot.png,mocha.plymouth,mocha.script}
# Use the same package list, links and session units as the normal setup.
export HOME="$skel" XDG_DATA_HOME="$skel/.local/share" XDG_CONFIG_HOME="$skel/.config"
source ./setup.sh
printf '%s\n' arch-desktop-install-v1 > "$root/root/.arch-desktop-install"
printf '%s\n' "${hyprland_packages[@]}" > "$root/root/hyprland.packages"
printf '%s\n' "${kde_packages[@]}" > "$root/root/kde.packages"
{
  printf '%s\n' "${packages[@]}" "${kde_packages[@]}" kdialog "${aur_packages[@]}" calamares bun-bin
  cat iso/packages.x86_64
} | LC_ALL=C sort -u > "$profile/packages.x86_64"
link_config() {
  local src=$2 dst=$3
  [[ $dst == "$skel/"* && ! -L $src ]] || exit 1
  mkdir -p "${dst%/*}"
  if [[ -d $src ]]; then
    # Only tracked files from whole-directory links (nvim and quickshell).
    mkdir -p "$dst"
    git ls-files -z -- "${src#"$repo/"}" |
      while IFS= read -r -d '' path; do
        [[ -f $path && ! -L $path ]] || exit 1
        install -D -m "$(stat -c %a "$path")" "$path" "$dst/${path#*/}"
      done
  else
    cp "$src" "$dst"
  fi
}
link_configs
(( failures == 0 ))
# The configs are branded for CachyOS. This image is plain Arch.
sed -i 's/ CachyOS", "format"/ Arch", "format"/' "$skel/.config/fastfetch/config.jsonc"
install -Dm644 wallpapers/851.jpg "$skel/Pictures/Wallpapers/851.jpg"
ln -s ../../Pictures/Wallpapers/851.jpg "$skel/.config/hypr/current-wallpaper"
magick wallpapers/851.jpg "${background_args[@]}" "$root/root/image/greetd/background.jpg"
# Relative links survive copying the skeleton to an arbitrary account.
while read -r command unit target; do
  dir="$skel/.config/systemd/user/${target:-$session_target}.wants"
  mkdir -p "$dir"
  if [[ -f "$skel/.config/systemd/user/$unit" ]]; then
    ln -s "../$unit" "$dir/$unit"
  else
    ln -s "/usr/lib/systemd/user/$unit" "$dir/$unit"
  fi
done < <(session_units)
cat > "$skel/.config/mimeapps.list" <<'MIME'
[Default Applications]
application/pdf=org.pwmt.zathura-pdf-poppler.desktop
text/html=helium.desktop
x-scheme-handler/https=helium.desktop
x-scheme-handler/http=helium.desktop
video/mp4=mpv.desktop
video/x-matroska=mpv.desktop
MIME
cat > "$skel/.config/kdeglobals" <<'KDE'
[General]
ColorScheme=CatppuccinMocha
TerminalApplication=ghostty
[Icons]
Theme=Papirus-Dark
[KDE]
widgetStyle=Breeze
KDE
if [[ ${2:-} != --offline-check ]]; then
  command -v unzip >/dev/null
  fetch_mpv_scripts --image
  [[ -s "$skel/.config/mpv/scripts/uosc/main.lua" && -s "$skel/.config/mpv/scripts/thumbfast.lua" ]]
  (( failures == 0 ))
fi

# Archiso copies airootfs without preserving file modes. Restore execute
# permission explicitly for helpers and scripts shipped in the user skeleton.
while IFS= read -r -d '' executable; do
  printf 'file_permissions[%q]="0:0:755"\n' "${executable#"$root"}"
done < <(find "$root/usr/local" "$skel" -type f -perm /111 -print0) >> "$profile/profiledef.sh"
