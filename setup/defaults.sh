# shellcheck shell=bash disable=SC2034,SC2154

login_shell() {
  local shell=/usr/bin/fish current
  command_available "$shell" "the login shell" || return 0
  current="$(getent passwd "$USER" | cut -d: -f7)"
  [[ "$current" == */fish ]] && grep -Fxq -- "$current" /etc/shells && return 0
  if ! grep -Fxq -- "$shell" /etc/shells; then
    printf 'Login shell not changed: %s is not in /etc/shells\n' "$shell" >&2
    record_failure
    return 0
  fi
  if sudo usermod --shell "$shell" "$USER"; then
    printf 'fish is the login shell from the next login\n'
  else
    record_failure
  fi
}

default_browser() {
  command_available helium-browser "the default browser" || return 0
  [[ "$(xdg-settings get default-web-browser 2>/dev/null)" == helium.desktop ]] && return 0
  if xdg-settings set default-web-browser helium.desktop &&
    xdg-mime default helium.desktop application/xhtml+xml; then
    printf 'Helium is the default browser\n'
  else
    record_failure
  fi
}

mpv_single_window() {
  local entry="${XDG_DATA_HOME:-$HOME/.local/share}/applications/mpv.desktop" content
  content="$(sed "s|^Exec=.*|Exec=python3 \"$config_dir/mpv/open.py\" %U|" /usr/share/applications/mpv.desktop)" || {
    record_failure
    return 0
  }
  [[ "$content" == "$(cat "$entry" 2>/dev/null)" ]] && return 0
  if mkdir -p -- "${entry%/*}" && printf '%s\n' "$content" >"$entry"; then
    printf 'mpv opens files in one window\n'
  else
    record_failure
  fi
}

default_player() {
  local types
  command_available mpv "the default player" || return 0
  mpv_single_window
  [[ "$(xdg-mime query default video/mp4 2>/dev/null)" == mpv.desktop ]] && return 0
  mapfile -t types < <(sed -n 's/^MimeType=//p' /usr/share/applications/mpv.desktop |
    tr ';' '\n' | grep -E '^(audio|video)/')
  if ((${#types[@]})) && xdg-mime default mpv.desktop "${types[@]}"; then
    printf 'mpv is the default player\n'
  else
    record_failure
  fi
}

vscode_password_store() {
  local argv="$HOME/.vscode/argv.json" done=0
  command_available code "VS Code's password store" || return 0
  grep -q '"password-store"' "$argv" 2>/dev/null && return 0
  if [[ ! -e "$argv" ]]; then
    mkdir -p -- "${argv%/*}" && printf '{\n\t"password-store": "kwallet6"\n}\n' >"$argv" && done=1
  elif grep -q '^{[[:space:]]*$' "$argv"; then
    sed -i '0,/^{[[:space:]]*$/s//{\n\t"password-store": "kwallet6",/' "$argv" && done=1
  fi
  if ((done)); then
    printf 'VS Code keeps its passwords in KWallet\n'
  else
    printf 'Could not add "password-store": "kwallet6" to %s\n' "$argv" >&2
    record_failure
  fi
}
