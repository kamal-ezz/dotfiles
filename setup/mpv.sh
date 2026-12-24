# shellcheck shell=bash disable=SC2034,SC2154
# Variables shared with setup.sh and the other files trip those two checks.
# mpv's interface. Sourced by setup.sh.

# mpv's interface, uosc, and thumbfast, which gives its timeline thumbnails,
# aren't packaged: fetch these versions into ~/.config/mpv. To update, change
# a version here (and uosc's checksum: GitHub lists it with the release).
uosc_version=5.13.0
uosc_sha256=4be9da3289285300fa374496c3f1bfd7bb20ac08e890d25bd5a06b28eebe4882
thumbfast_commit=3b02f84d6f1fd2fd94110357e06b989883420a8c

# Keep the installed interface available until the unpacked copy is ready.
# GNU mv exchanges the directories atomically on the same filesystem.
replace_uosc() {
  if [[ -e "$2" || -L "$2" ]]; then
    mv --exchange --no-copy -T -- "$1" "$2"
  else
    mv -T -- "$1" "$2"
  fi
}

# uosc groups all three window controls. Keep its native close button and
# let the title bar handle positioning, clicks and fading.
configure_uosc_buttons() {
  local bar="$1/elements/TopBar.lua"
  grep -Fq 'self.buttons = {close}' "$bar" && return 0
  sed -i "s/self\.buttons = options\.top_bar_controls == 'left' and {close, max, min} or {min, max, close}/self.buttons = {close}/" "$bar" &&
    grep -Fq 'self.buttons = {close}' "$bar"
}

fetch_mpv_scripts() {
  local mpv_dir="$config_dir/mpv" tmp
  [[ ${1:-} == --image ]] || command_available mpv "uosc and thumbfast" || return 0
  command_available unzip "uosc" || return 0
  mkdir -p -- "$mpv_dir/scripts" || {
    record_failure
    return 0
  }

  if [[ ! -s "$mpv_dir/scripts/uosc/main.lua" || "$(cat "$mpv_dir/scripts/uosc/.version" 2>/dev/null)" != "$uosc_version" ]]; then
    tmp="$(mktemp -d -- "$mpv_dir/.uosc.XXXXXXXX")" || {
      record_failure
      return 0
    }
    # The release has the scripts/ and fonts/ folders of an mpv config folder.
    if curl -fsSL -o "$tmp/uosc.zip" \
      "https://github.com/tomasklaen/uosc/releases/download/$uosc_version/uosc.zip" &&
      sha256sum --quiet -c <<<"$uosc_sha256  $tmp/uosc.zip" &&
      unzip -q "$tmp/uosc.zip" -d "$tmp" &&
      [[ -s "$tmp/scripts/uosc/main.lua" ]] &&
      configure_uosc_buttons "$tmp/scripts/uosc" &&
      printf '%s\n' "$uosc_version" >"$tmp/scripts/uosc/.version" &&
      install -Dm644 -t "$mpv_dir/fonts" -- "$tmp"/fonts/* &&
      replace_uosc "$tmp/scripts/uosc" "$mpv_dir/scripts/uosc"; then
      printf 'Installed uosc %s\n' "$uosc_version"
    else
      printf 'Could not install uosc %s\n' "$uosc_version" >&2
      record_failure
    fi
    rm -rf -- "$tmp"
  elif ! configure_uosc_buttons "$mpv_dir/scripts/uosc"; then
    printf 'Could not configure uosc window controls\n' >&2
    record_failure
  fi

  if [[ ! -s "$mpv_dir/scripts/thumbfast.lua" || "$(cat "$mpv_dir/scripts/.thumbfast-version" 2>/dev/null)" != "$thumbfast_commit" ]]; then
    tmp=$(mktemp -- "$mpv_dir/scripts/.thumbfast.XXXXXXXX") || {
      record_failure
      return 0
    }
    if curl -fsSL -o "$tmp" \
      "https://raw.githubusercontent.com/po5/thumbfast/$thumbfast_commit/thumbfast.lua" &&
      [[ -s "$tmp" ]] && mv -T -- "$tmp" "$mpv_dir/scripts/thumbfast.lua" &&
      printf '%s\n' "$thumbfast_commit" >"$mpv_dir/scripts/.thumbfast-version"; then
      printf 'Installed thumbfast %s\n' "${thumbfast_commit:0:7}"
    else
      rm -f -- "$tmp"
      printf 'Could not install thumbfast\n' >&2
      record_failure
    fi
  fi
}
