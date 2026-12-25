# shellcheck shell=bash disable=SC2034,SC2154

greeter_wallpaper=/var/lib/greeter-wallpaper

greeter_background() {
  [[ -e "$wallpaper" ]] || return 0
  command_available magick "the login screen's background" || return 1
  if [[ ! -O "$greeter_wallpaper" ]] && ! sudo install -d -m755 -o "$(id -un)" -g "$(id -gn)" "$greeter_wallpaper"; then
    record_failure
    return 1
  fi
  if ! "$repo_dir/greetd/background.sh"; then
    record_failure
    return 1
  fi
}

login_screen() {
  local before=$failures
  command_available greetd "the login screen" || return 0
  command_available sway "the login screen" || return 0
  command_available regreet "the login screen" || return 0

  greeter_background || return 0
  install_root "$repo_dir/greetd/sway.conf" /etc/greetd/sway.conf
  install_root "$repo_dir/greetd/hidden-session.desktop" /etc/greetd/data/wayland-sessions/sway.desktop
  install_root "$repo_dir/greetd/regreet.toml" /etc/greetd/regreet.toml
  install_root "$repo_dir/greetd/regreet.css" /etc/greetd/regreet.css
  install_root "$repo_dir/greetd/hidden-session.desktop" /etc/greetd/data/wayland-sessions/hyprland.desktop
  install_root "$repo_dir/greetd/pam" /etc/pam.d/greetd

  ((failures == before)) || return 0
  install_root "$repo_dir/greetd/config.toml" /etc/greetd/config.toml
  ((failures == before)) || return 0
  systemctl is-enabled --quiet greetd.service && return 0
  if sudo systemctl enable --force greetd.service; then
    printf 'greetd is the login screen from the next boot. If it doesn'\''t come up:\n'
    printf '  press Ctrl+Alt+F3 and log in; uwsm start hyprland-uwsm.desktop starts Hyprland,\n'
    printf '  and journalctl -b -u greetd and (as root) /var/log/regreet/log say why.\n'
  else
    record_failure
  fi
}

remove_sddm() {
  local required
  pacman -Q sddm >/dev/null 2>&1 || return 0
  if ! systemctl is-enabled --quiet greetd.service || ! systemctl is-active --quiet greetd.service; then
    printf 'SDDM is still installed: reboot into greetd, then run setup.sh again to remove it\n'
    return 0
  fi
  required="$(LC_ALL=C pacman -Qi sddm | sed -n 's/^Required By *: *//p')"
  if [[ "$required" != None ]]; then
    printf 'Keeping SDDM (disabled): needed by %s\n' "$required"
    return 0
  fi
  sudo pacman -Rns sddm || record_failure
}
