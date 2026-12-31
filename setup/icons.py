import tempfile
from pathlib import Path

from common import CONFIG, DATA, HOME, command_available, download, fail, record_failure, run

ICONS = "Colloid-Teal-Dark"
ICONS_COMMIT = "e3a8f89fac888af715233f8f8ef0a5b1e350f0dd"
ICONS_URL = f"https://github.com/vinceliuice/Colloid-icon-theme/archive/{ICONS_COMMIT}.tar.gz"
ICONS_SHA256 = "24734123d28858c5fad0fe84c92de22be5cdb46e9dc5af9bcb47952e7f9281e2"

CURSOR = "Bibata-Modern-Classic"
CURSOR_SIZE = "22"
CURSOR_URL = f"https://github.com/ful1e5/Bibata_Cursor/releases/download/v2.0.6/{CURSOR}.tar.xz"
CURSOR_SHA256 = "4cfe5256374d7a465e05d6590dbc10745dc9d362bf955eaa2ac79b4070b0f3aa"


def install_icons(directory):
    target = DATA / "icons"
    if (target / ICONS / "index.theme").exists():
        return True
    installer = directory / f"Colloid-icon-theme-{ICONS_COMMIT}/install.sh"
    return download(ICONS_URL, ICONS_SHA256, directory) and run(
        "bash", installer, "-d", target, "-t", "teal", quiet=True
    )


def install_cursor(directory):
    target = HOME / ".icons"
    if (target / CURSOR / "index.theme").exists():
        return True
    target.mkdir(exist_ok=True)
    return download(CURSOR_URL, CURSOR_SHA256, directory) and run("cp", "-r", directory / CURSOR, target)


def use_theme():
    settings = [
        ("kdeglobals", "Icons", "Theme", ICONS),
        ("kcminputrc", "Mouse", "cursorTheme", CURSOR),
        ("kcminputrc", "Mouse", "cursorSize", CURSOR_SIZE),
    ]
    if command_available("kwriteconfig6", "the KDE icons and cursor"):
        for file, group, key, value in settings:
            if not run("kwriteconfig6", "--file", CONFIG / file, "--group", group, "--key", key, value):
                record_failure()
    if command_available("gsettings", "the GTK icons and cursor"):
        for key, value in (("icon-theme", ICONS), ("cursor-theme", CURSOR), ("cursor-size", CURSOR_SIZE)):
            if not run("gsettings", "set", "org.gnome.desktop.interface", key, value):
                record_failure()


def install_icons_and_cursor():
    with tempfile.TemporaryDirectory(prefix="icons.") as temp:
        for name, install in ((ICONS, install_icons), (CURSOR, install_cursor)):
            if not install(Path(temp)):
                fail(f"Could not install {name}")
                return
    use_theme()
