from pathlib import Path

from common import HOME, REPO, command_available, read_text, record_failure, run

ZSH_HOOK = '[[ -r "$HOME/.config/dotfiles/theme.zsh" ]] && source "$HOME/.config/dotfiles/theme.zsh"'
QVIEW = Path("/Applications/qView.app")


def load_zsh_theme(check=False):
    zshrc = HOME / ".zshrc"
    if ZSH_HOOK in read_text(zshrc).splitlines():
        return
    if check:
        print(f"Would load the theme from {zshrc}")
        return
    with zshrc.open("a", encoding="utf-8") as file:
        file.write(f"\n{ZSH_HOOK}\n")
    print(f"Added the theme to {zshrc}")


def default_image_viewer():
    if not QVIEW.is_dir() or not command_available("swift", "the default image viewer"):
        return
    if not run("swift", REPO / "macos/default_image_viewer.swift", QVIEW):
        record_failure()
