# shellcheck shell=bash disable=SC2034,SC2154

# Not wayland-session@hyprland.desktop.target: that is a dependency loop.
session_target="wayland-session-xdg-autostart@hyprland.desktop.target"

session_service() {
  local command="$1" unit="$2" target="${3:-$session_target}"
  command_available "$command" "$unit" || return 0

  if [[ -e "$config_dir/systemd/user/$target.wants/$unit" ]]; then
    return 0
  fi

  if systemctl --user --quiet add-wants "$target" "$unit"; then
    printf 'Enabled %s (starts with the next Hyprland session)\n' "$unit"
  else
    record_failure
  fi
}

enable_system_services() {
  local unit
  for unit in NetworkManager.service bluetooth.service power-profiles-daemon.service; do
    systemctl cat "$unit" >/dev/null 2>&1 || continue
    systemctl is-enabled --quiet "$unit" && continue
    if sudo systemctl enable --now "$unit"; then
      printf 'Enabled %s\n' "$unit"
    else
      record_failure
    fi
  done
}

enable_session_services() {
  local command unit target
  if command_available uwsm "Hyprland session services"; then
    systemctl --user daemon-reload || record_failure
    while read -r command unit target; do
      [[ -z "$command" || "$command" == \#* ]] && continue
      session_service "$command" "$unit" "$target"
    done < <(session_units)
  fi
}

session_units() {
  cat <<SERVICES
qs                                                  moonlight-shell.service
hyprpaper                                           hyprpaper.service
hypridle                                            hypridle.service
hyprsunset                                          hyprsunset.service
mako                                                mako.service
fumon                                               fumon.service
/usr/lib/polkit-kde-authentication-agent-1          polkit-agent.service
cliphist                                            cliphist.service
fuzzel                                              unlock-drive.service
mako                                                notification-log.service
mako                                                usb-notify.service
/usr/lib/pam_kwallet_init                           kwallet-pam.service
SERVICES
}
