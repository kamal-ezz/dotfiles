import tempfile
from pathlib import Path

from common import DATA, capture, download, fail, run

FAMILY = "JetBrainsMono Nerd Font Mono"
VERSION = "3.5.1"
URL = f"https://github.com/ryanoasis/nerd-fonts/releases/download/v{VERSION}/JetBrainsMono.tar.xz"
SHA256 = "04d5e8f903693f9dd13e16f867e994834e681eb3c72c0d337a770dcda09010cf"


def install_font():
    if FAMILY in capture("fc-list", ":", "family"):
        return
    target = DATA / "fonts/JetBrainsMono"
    with tempfile.TemporaryDirectory(prefix="font.") as temp:
        directory = Path(temp)
        if not download(URL, SHA256, directory) or not run(
            "install", "-Dm644", "-t", target, *sorted(directory.glob("*.ttf"))
        ):
            fail(f"Could not install {FAMILY}")
            return
    run("fc-cache", target)
    print(f"Installed {FAMILY} {VERSION}")
