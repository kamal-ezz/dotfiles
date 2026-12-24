# shellcheck shell=bash disable=SC2034,SC2154
# Variables shared with setup.sh and the other files trip those two checks.
# Helpers the other files share. Sourced by setup.sh.

# Missing commands skip a step. Count errors and continue with independent
# steps. Helpers return nonzero when their caller must stop dependent work.
# report_results sets the final exit status from the accumulated count.
record_failure() {
  failures=$((failures + 1))
}

command_available() {
  local command="$1" target="$2"
  command -v "$command" >/dev/null 2>&1 && return 0
  printf 'Skipping %s: %s is not installed\n' "$target" "$command" >&2
  return 1
}

is_cachyos() {
  grep -qx 'ID=cachyos' /etc/os-release
}

install_root() {
  local source="$1" target="$2"
  cmp -s -- "$source" "$target" && return 0
  if sudo install -Dm644 -- "$source" "$target"; then
    printf 'Installed %s\n' "$target"
  else
    record_failure
  fi
}

report_results() {
  if ((${#backups[@]})); then
    printf '\nMoved aside (delete once you have checked them):\n'
    printf '  %s\n' "${backups[@]}"
  fi

  if ((failures)); then
    printf '\n%d step(s) failed, see the messages above.\n' "$failures" >&2
    exit 1
  fi
}
