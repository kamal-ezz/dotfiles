import platform
import tempfile
from pathlib import Path

from common import HOME, add_to_path, capture, download, fail, run

VERSION = "1.28.1"
SHA256 = {
    "x86_64": "e37c84a07c3ed34da273934c2474380ddac1f1c67a6593051e8a938b04e3e168",
    "aarch64": "d75976c3c9dc52da148657e7615ac04f7aa93ae0c87e5c67cd938e252812bdb4",
}


def install_starship():
    binary = HOME / ".local/bin/starship"
    if not binary.exists() or f"starship {VERSION}" not in capture(binary, "--version"):
        machine = platform.machine()
        url = (
            "https://github.com/starship/starship/releases/download/"
            f"v{VERSION}/starship-{machine}-unknown-linux-musl.tar.gz"
        )
        with tempfile.TemporaryDirectory(prefix="starship.") as temp:
            directory = Path(temp)
            if (
                machine not in SHA256
                or not download(url, SHA256[machine], directory)
                or not run("install", "-Dm755", directory / "starship", binary)
            ):
                fail(f"Could not install Starship {VERSION}")
                return
        print(f"Installed Starship {VERSION}")
    add_to_path(binary.parent)
