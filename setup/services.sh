# shellcheck shell=bash disable=SC2034,SC2154
# Variables shared with setup.sh and the other files trip those two checks.
# System services, and the user services of the Hyprland session. Sourced by setup.sh.

# UWSM's autostart target for Hyprland. It comes after the graphical session
# is up, as the services need a display.
# (wayland-session@hyprland.desktop.target would be a dependency loop: the
# session waits for that target, which would wait for the services.)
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

# Arch enables no service on install. These are the ones the bar's panels
# talk to (UPower starts on demand).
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

# UWSM starts these services with Hyprland and stops them at logout.
# Each row lists the required command, unit and optional earlier target.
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
