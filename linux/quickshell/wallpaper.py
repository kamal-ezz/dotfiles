import json
import os
import subprocess
import sys
import tempfile
from pathlib import Path

HYPR = Path.home() / ".config/hypr"
CURRENT = HYPR / "current-wallpaper"
GREETER = Path(__file__).resolve().parent.parent / "greetd/background.sh"
IMAGES = {".png", ".jpg", ".jpeg", ".webp"}


def find_images():
    result = subprocess.run(["xdg-user-dir", "PICTURES"], stdout=subprocess.PIPE, text=True, check=True)
    pictures = Path(result.stdout.strip())
    files = [
        *sorted((pictures / "Wallpapers").rglob("*"), key=lambda path: str(path).casefold()),
        *sorted(pictures.glob("*"), key=lambda path: str(path).casefold()),
    ]
    images = [path for path in files if path.suffix.lower() in IMAGES and path.is_file() and not path.is_symlink()]
    return list(dict.fromkeys(str(path.resolve()) for path in images))


def set_wallpaper(image):
    if not image.is_file() or (CURRENT.exists() and not CURRENT.is_symlink()):
        sys.exit(1)
    subprocess.run(["hyprctl", "hyprpaper", "wallpaper", f",{image},cover"], check=True)
    with tempfile.TemporaryDirectory(prefix=".scene.", dir=HYPR) as temp:
        link = Path(temp) / "next"
        link.symlink_to(os.path.relpath(image.resolve(), HYPR.resolve()))
        link.replace(CURRENT)
    subprocess.Popen([GREETER], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, start_new_session=True)


def main():
    if len(sys.argv) > 1:
        set_wallpaper(Path(sys.argv[1]))
    else:
        print(json.dumps({"current": os.path.realpath(CURRENT), "files": find_images()}))


if __name__ == "__main__":
    try:
        main()
    except subprocess.CalledProcessError as error:
        sys.exit(error.returncode)
