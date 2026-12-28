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
from recolor import COPIES, source_for


def in_config(system, command, *paths):
    return [(command, f"{system}/{path}", CONFIG / path) for path in paths]


shared = partial(in_config, "shared")
linux = partial(in_config, "linux")
macos = partial(in_config, "macos", None)


def user_unit(command, unit):
    return (command, f"linux/systemd/{unit}", CONFIG / "systemd/user" / unit)


SHARED = [
    (None, "setup/switch_theme.py", HOME / ".local/bin/theme"),
    ("tmux", "shared/tmux.conf", HOME / ".tmux.conf"),
    *shared("bat", "bat/config"),
    *shared("btop", "btop/btop.conf", "btop/themes/nebula-drift.theme"),
    *shared("delta", "git/config"),
    *shared("kitty", "kitty/nebula-drift.conf"),
    *shared("mpv", "mpv/scripts/playlists.lua"),
    *shared("nvim", "nvim"),
    *shared("starship", "starship.toml"),
]

MACOS = [
    (None, "macos/zsh/theme.zsh", CONFIG / "dotfiles/theme.zsh"),
    *macos(
        "fastfetch/config.jsonc",
        "fish/config.fish",
        "fzf/opts",
        "ghostty/config",
        "karabiner/karabiner.json",
        "kitty/kitty.conf",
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
        "yazi/yazi.toml",
    ),
]

LINUX = [
    (None, "linux/logos", CONFIG / "dotfiles/logos"),
    *linux("fastfetch", "fastfetch/config.jsonc", "fastfetch/logo.txt", "fastfetch/title.sh"),
    *linux("fc-match", "fontconfig/fonts.conf"),
    *linux("fish", "fish/config.fish"),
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
    *linux("yazi", "yazi"),
    ("dolphin", "linux/dolphin/NebulaDrift.colors", DATA / "color-schemes/NebulaDrift.colors"),
    ("gsettings", "linux/gtk/gtk.css", CONFIG / "gtk-3.0/gtk.css"),
    ("gsettings", "linux/gtk/gtk.css", CONFIG / "gtk-4.0/gtk.css"),
]

HYPRLAND = [
    *linux("brightnessctl", "hypr/brightness.py", "hypr/kbdlight.py"),
    *linux("fuzzel", "fuzzel/fuzzel.ini", "fuzzel/launcher.py", "hypr/unlock_drive.py"),
    *linux("hypridle", "hypr/hypridle.conf"),
    *linux(
        "hyprland",
        "hypr/hyprland.lua",
        "hypr/appearance.lua",
        "hypr/animations.lua",
        "hypr/input.lua",
        "hypr/binds.lua",
        "hypr/windows.lua",
        "hypr/screenshot.py",
        "hypr/capture.py",
        "hypr/session.py",
        "xdg-desktop-portal/hyprland-portals.conf",
    ),
    *linux("hyprlock", "hypr/hyprlock.conf"),
    *linux("hyprpaper", "hypr/hyprpaper.conf"),
    *linux("hyprsunset", "hypr/hyprsunset.conf", "hypr/nightlight.py"),
    *linux("mako", "mako/config", "hypr/dnd.py", "hypr/usb_notify.py"),
    *linux("qs", "quickshell", "hypr/battery.py", "hypr/lock.py"),
    *linux("qt6ct", "qt6ct/qt6ct.conf", "qt6ct/colors/nebula-drift.conf"),
    *linux("systemd-inhibit", "hypr/keepawake.py"),
    *linux("uwsm", "uwsm/env-hyprland", "uwsm/fumon/notify-send"),
    *linux("wpctl", "hypr/volume.py"),
    ("hyprland", "linux/icons/default/index.theme", DATA / "icons/default/index.theme"),
    user_unit("cliphist", "cliphist.service"),
    user_unit("fuzzel", "unlock-drive.service"),
    user_unit("mako", "notification-log.service"),
    user_unit("mako", "usb-notify.service"),
    user_unit("pacman", "moonlight-advisories.service"),
    user_unit("pacman", "moonlight-advisories.timer"),
    user_unit("qs", "moonlight-shell.service"),
    user_unit("uwsm", "fumon.service.d/readable-names.conf"),
    user_unit("pam_kwallet_init", "kwallet-pam.service"),
    user_unit("polkit-kde-authentication-agent-1", "polkit-agent.service"),
]

HYPRLAND_SOURCES = [
    "linux/greetd/background.sh",
    "linux/greetd/config.toml",
    "linux/greetd/hidden-session.desktop",
    "linux/greetd/pam",
    "linux/greetd/regreet.css",
    "linux/greetd/regreet.toml",
    "linux/greetd/sway.conf",
    "linux/hypr/desktop.py",
    "linux/quickshell/charge.py",
    "linux/quickshell/clipboard.py",
    "linux/quickshell/lock/background.frag.qsb",
    "linux/quickshell/lock/shell.qml",
    "linux/quickshell/notification_log.py",
    "linux/quickshell/security.py",
    "linux/quickshell/shell.qml",
    "linux/quickshell/wallpaper.py",
    "shared/wallpapers/851.jpg",
]


def config_links(hyprland):
    if ON_MACOS:
        return [(None, source, target) for _, source, target in SHARED + MACOS]
    return SHARED + LINUX + (HYPRLAND if hyprland else [])


def needs_exec(source):
    if source in ("linux/uwsm/fumon/notify-send", "setup/switch_theme.py"):
        return True
    return source.startswith("linux/hypr/") and (REPO / source).read_bytes().startswith(b"#!")


def check_sources(hyprland):
    for _, source, _ in config_links(hyprland):
        path = REPO / source
        if not path.exists():
            fail(f"Missing source: {source}")
        elif needs_exec(source) and not os.access(path, os.X_OK):
            fail(f"Not executable: {source}")
    for source in ["shared/nvim/init.lua", *(HYPRLAND_SOURCES if hyprland else [])]:
        if not has_content(REPO / source):
            fail(f"Missing or empty source: {source}")


def links_to(target, source):
    return target.is_symlink() and target.exists() and source.exists() and target.samefile(source)


def preview_links(hyprland):
    for command, source, target in config_links(hyprland):
        if links_to(target, source_for(source)) or (command and not command_available(command, target)):
            continue
        print(f"Would {'back up and link' if os.path.lexists(target) else 'link'} {target}")


def link_configs(hyprland):
    for command, source, target in config_links(hyprland):
        link_config(command, source_for(source), target)


def repoint(source, target, copied):
    versions = {False: REPO / source, True: COPIES / source}
    if target.is_symlink() and os.readlink(target) == str(versions[not copied]):
        fresh = target.with_name(f".{target.name}.new")
        fresh.unlink(missing_ok=True)
        fresh.symlink_to(versions[copied])
        fresh.replace(target)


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
            ours = os.readlink(entry.path).startswith((f"{REPO}/", f"{COPIES}/"))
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
