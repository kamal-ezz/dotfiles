import os
from functools import partial

from common import (
    CONFIG,
    DATA,
    HOME,
    ON_MACOS,
    REPO,
    STAMP,
    Results,
    command_available,
    fail,
    has_content,
    warn,
)


def in_config(system, command, *paths):
    return [(command, f"{system}/{path}", CONFIG / path) for path in paths]


shared = partial(in_config, "shared")
linux = partial(in_config, "linux")
macos = partial(in_config, "macos", None)


SHARED = [
    ("tmux", "shared/tmux.conf", HOME / ".tmux.conf"),
    *shared("mpv", "mpv/scripts/playlists.lua"),
    *shared("nvim", "nvim"),
    *shared("starship", "starship.toml"),
]

MACOS = [
    *macos(
        "fastfetch/config.jsonc",
        "fzf/opts",
        "ghostty/config",
        "karabiner",
        "kitty/kitty.conf",
        "kitty/nebula-drift.conf",
        "kitty/tab_bar.py",
        "lazygit/config.yml",
        "mpv/input.conf",
        "mpv/mpv.conf",
        "mpv/script-opts/uosc.conf",
        "mpv/scripts/audio-visualizer.lua",
        "mpv/scripts/inhibit-sleep.lua",
        "mpv/scripts/player-chrome.lua",
        "mpv/scripts/playlist.lua",
        "mpv/scripts/title-bar.lua",
    ),
]

LINUX = [
    *linux("fastfetch", "fastfetch/config.jsonc", "fastfetch/logo.txt", "fastfetch/title.sh"),
    *linux("fc-match", "fontconfig/fonts.conf"),
    *linux("ghostty", "ghostty/config.ghostty", "ghostty/tabs.css"),
    *linux("kitty", "kitty/kitty.conf"),
    *linux(
        "mpv",
        "mpv/mpv.conf",
        "mpv/input.conf",
        "mpv/open.py",
        "mpv/script-opts/uosc.conf",
        "mpv/scripts/desktop.lua",
        "mpv/scripts/resume.lua",
    ),
]


def config_links():
    if ON_MACOS:
        return [(None, source, target) for _, source, target in SHARED + MACOS]
    return SHARED + LINUX


def check_sources():
    for _, source, _ in config_links():
        if not (REPO / source).exists():
            fail(f"Missing source: {source}")
    if not has_content(REPO / "shared/nvim/init.lua"):
        fail("Missing or empty source: shared/nvim/init.lua")


def links_to(target, source):
    return target.is_symlink() and target.exists() and source.exists() and target.samefile(source)


def preview_links():
    for command, source, target in config_links():
        if links_to(target, REPO / source) or (command and not command_available(command, target)):
            continue
        print(f"Would {'back up and link' if os.path.lexists(target) else 'link'} {target}")


def link_configs():
    for command, source, target in config_links():
        link_config(command, REPO / source, target)


def backup_path(target):
    backup = target.with_name(f"{target.name}.bak.{STAMP}")
    suffix = 0
    while os.path.lexists(backup):
        suffix += 1
        backup = target.with_name(f"{target.name}.bak.{STAMP}.{suffix}")
    return backup


def link_config(command, source, target):
    if (command and not command_available(command, target)) or links_to(target, source):
        return
    backup = None
    if os.path.lexists(target):
        backup = backup_path(target)
        try:
            target.rename(backup)
        except OSError as error:
            fail(f"Could not back up {target}: {error.strerror}")
            return
    try:
        target.parent.mkdir(parents=True, exist_ok=True)
        target.symlink_to(source)
        print(f"Linked {target}")
    except OSError as error:
        fail(f"Could not link {target}: {error.strerror}")
        if backup and not os.path.lexists(target):
            backup.rename(target)
            warn(f"Restored {target} after link failure")
            return
    if backup:
        Results.backups.append(backup)


def find_stale(directory, depth):
    try:
        entries = list(os.scandir(directory))
    except OSError:
        return
    for entry in entries:
        if entry.is_symlink():
            ours = os.readlink(entry.path).startswith(f"{REPO}/")
            if ours and not os.path.exists(entry.path) and ".bak." not in entry.path:
                yield entry.path
        elif depth > 1 and entry.is_dir(follow_symlinks=False):
            yield from find_stale(entry.path, depth - 1)


def stale_links():
    return [link for root, depth in ((HOME, 1), (CONFIG, 4), (DATA, 4)) for link in find_stale(root, depth)]


def prune_links(check=False):
    for link in stale_links():
        if check:
            print(f"Would remove stale link {link}")
            continue
        try:
            os.unlink(link)
            print(f"Removed {link}: its config is gone")
        except OSError as error:
            fail(f"Could not remove {link}: {error.strerror}")
