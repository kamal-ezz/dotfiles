# shellcheck shell=bash disable=SC2034,SC2154
# Variables shared with setup.sh and the other files trip those two checks.
# The wallpaper, and the KDE and GTK apps' look. Sourced by setup.sh.

# Seed the picker without replacing a user's wallpaper or selection.
install_wallpaper() {
  local pictures image
  pictures=$(xdg-user-dir PICTURES) || { record_failure; return; }
  image="$pictures/Wallpapers/851.jpg"
  if [[ ! -e "$image" ]]; then
    if ! mkdir -p -- "$pictures/Wallpapers" ||
      ! cp -nT -- "$repo_dir/wallpapers/851.jpg" "$image"; then
      record_failure
      return
    fi
  fi
  if [[ ! -e "$wallpaper" ]]; then
    link_config hyprpaper "$image" "$wallpaper"
  fi
}

# KDE apps also take colours, icons and their terminal from kdeglobals, which
# Plasma's settings would write. The colour scheme is copied in whole, as KDE
# apps read the colours from there, and again when its file changes.
theme_kde_apps() {
  local scheme="$repo_dir/dolphin/CatppuccinMocha.colors" file="$config_dir/kdeglobals"
  local hash line group=""
  command_available kwriteconfig6 "the KDE apps' theme" || return 0
  set_kde() { kwriteconfig6 --file "$file" --group "$1" --key "$2" -- "$3"; }

  hash="$(sha1sum <"$scheme" | cut -d' ' -f1)"
  if [[ "$(kreadconfig6 --file "$file" --group General --key ColorSchemeHash)" != "$hash" ]]; then
    while IFS= read -r line; do
      if [[ "$line" == \[*\] ]]; then
        group="${line:1:-1}"
      elif [[ "$line" == *=* ]] && ! set_kde "$group" "${line%%=*}" "${line#*=}"; then
        record_failure
        return 0
      fi
    done <"$scheme"
    set_kde General ColorSchemeHash "$hash" && printf 'KDE apps use Catppuccin Mocha\n'
  fi

  # Dolphin's Open Terminal (Shift+F4) starts Ghostty rather than Konsole, as
  # its own process: a running one would open the window in its own folder.
  # TerminalService would take precedence.
  # Without UiSettings' ColorScheme, KDE apps pick Breeze over the colours above.
  if ! set_kde Icons Theme Papirus-Dark ||
    ! set_kde UiSettings ColorScheme CatppuccinMocha ||
    ! set_kde KDE widgetStyle Breeze ||
    ! set_kde General TerminalApplication "ghostty --gtk-single-instance=false" ||
    ! kwriteconfig6 --file "$file" --group General --key TerminalService --delete; then
    record_failure
  fi
}

# GTK apps, and those that ask the portal (Helium), are dark too.
theme_gtk_apps() {
  local key value
  command_available gsettings "the GTK apps' theme" || return 0
  while read -r key value; do
    gsettings set org.gnome.desktop.interface "$key" "$value" || record_failure
  done <<'SETTINGS'
color-scheme prefer-dark
gtk-theme adw-gtk3-dark
icon-theme Papirus-Dark
cursor-theme breeze_cursors
cursor-size 24
SETTINGS
}
