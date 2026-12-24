#!/usr/bin/env bash
set -uo pipefail

repo_dir="$(CDPATH='' cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)" || exit 1
config_dir="$HOME/.config"
data_dir="${XDG_DATA_HOME:-$HOME/.local/share}"
stamp="$(date +%Y%m%d-%H%M%S)"
# The bar's picker sets this link.
wallpaper="$config_dir/hypr/current-wallpaper"

failures=0
backups=()

# The steps main runs, by topic.
# shellcheck source=setup/common.sh
source "$repo_dir/setup/common.sh" || exit 1
# shellcheck source=setup/packages.sh
source "$repo_dir/setup/packages.sh" || exit 1
# shellcheck source=setup/links.sh
source "$repo_dir/setup/links.sh" || exit 1
# shellcheck source=setup/services.sh
source "$repo_dir/setup/services.sh" || exit 1
# shellcheck source=setup/theme.sh
source "$repo_dir/setup/theme.sh" || exit 1
# shellcheck source=setup/mpv.sh
source "$repo_dir/setup/mpv.sh" || exit 1
# shellcheck source=setup/defaults.sh
source "$repo_dir/setup/defaults.sh" || exit 1
# shellcheck source=setup/login_screen.sh
source "$repo_dir/setup/login_screen.sh" || exit 1

main() {
  local choice="" check=0 arg
  for arg in "$@"; do
    case "$arg" in
      --check) check=1 ;;
      --hyprland|--kde)
        if [[ -n $choice ]]; then
          printf 'Choose only one desktop.\n' >&2
          return 2
        fi
        choice=${arg#--} ;;
      *) printf 'Usage: %s [--check] [--hyprland | --kde]\n' "$0" >&2
         return 2 ;;
    esac
  done
  if ((check)) && [[ -z $choice ]]; then
    choice=hyprland
  fi
  while [[ -z $choice ]]; do
    printf 'Choose desktop [1] Hyprland or [2] KDE Plasma: ' >&2
    read -r choice || return 1
    case "${choice,,}" in
      1|hyprland) choice=hyprland ;;
      2|kde|plasma) choice=kde ;;
      *) printf 'Enter 1 or 2.\n' >&2; choice="" ;;
    esac
  done
  desktop=$choice
  if [[ $desktop == kde ]]; then
    packages=("${common_packages[@]}" "${kde_packages[@]}")
  fi
  if ((check)); then
    check_sources --check
    prune_links --check
    report_results
    return 0
  fi
  check_sources --validate
  ((failures == 0)) || report_results
  install_packages
  install_yt_dlp
  install_node_lts
  install_bun
  enable_system_services
  login_shell
  prune_links
  link_configs
  if [[ $desktop == hyprland ]]; then
    install_wallpaper
  fi
  theme_kde_apps
  theme_gtk_apps
  fetch_mpv_scripts
  default_browser
  default_player
  if command_available zathura "the PDF reader"; then
    xdg-mime default org.pwmt.zathura-pdf-poppler.desktop application/pdf || record_failure
  fi
  if [[ $desktop == hyprland ]]; then
    vscode_password_store
    enable_session_services
    login_screen
    if ((failures == 0)); then
      remove_sddm
    fi
  elif ! systemctl is-enabled --quiet plasmalogin.service; then
    if sudo systemctl enable --force plasmalogin.service; then
      printf 'Plasma Login Manager will start on the next boot.\n'
    else
      record_failure
    fi
  fi
  report_results
}

if [[ ${BASH_SOURCE[0]} == "$0" ]]; then
  main "$@"
fi
