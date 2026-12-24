# shellcheck shell=bash disable=SC2034,SC2154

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

theme_kde_apps() {
  local scheme="$repo_dir/dolphin/NebulaDrift.colors" file="$config_dir/kdeglobals"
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
    set_kde General ColorSchemeHash "$hash" && printf 'KDE apps use Nebula Drift\n'
  fi

  if ! set_kde Icons Theme Papirus-Dark ||
    ! set_kde UiSettings ColorScheme NebulaDrift ||
    ! set_kde KDE widgetStyle Breeze ||
    ! set_kde General TerminalApplication "ghostty --gtk-single-instance=false" ||
    ! kwriteconfig6 --file "$file" --group General --key TerminalService --delete; then
    record_failure
  fi
}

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
