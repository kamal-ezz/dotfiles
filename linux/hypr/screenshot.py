#!/usr/bin/python3
import sys
import tempfile
import time
from pathlib import Path

from desktop import call, color, read, run, usage

DIRECTORY = Path.home() / "Pictures/Screenshots"


def select_area():
    base, accent = color("base", "#0a0420"), color("accent", "#7c9bff")
    return read("slurp", "-b", f"{base}88", "-c", accent, "-s", f"{accent}22", "-w", "2")


def main():
    match sys.argv[1:]:
        case ["area", *_]:
            geometry = select_area()
            if not geometry:
                return
            area = ["-g", geometry]
        case ["full", *_]:
            area = []
        case _:
            return usage("area|full")

    DIRECTORY.mkdir(parents=True, exist_ok=True)
    prefix = time.strftime("%Y-%m-%d_%H-%M-%S-")
    with tempfile.NamedTemporaryFile(prefix=prefix, suffix=".png", dir=DIRECTORY, delete=False) as image:
        file = Path(image.name)
        if not run("grim", *area, str(file)):
            file.unlink()
            sys.exit(1)
        if call("wl-copy", "--type", "image/png", stdin=image).returncode != 0:
            sys.exit(1)
    run(
        "notify-send",
        "--app-name=Screenshot",
        f"--icon={file}",
        "Screenshot saved",
        f"{file.name} · copied to clipboard",
    )


if __name__ == "__main__":
    main()
