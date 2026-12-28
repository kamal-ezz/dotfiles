import os
import subprocess
import sys
from pathlib import Path

RUNTIME = Path(os.environ["XDG_RUNTIME_DIR"])
PAUSED = RUNTIME / "moonlight-clipboard-paused"
PRIVATE = RUNTIME / "moonlight-private"


def store():
    is_data = (os.environ.get("CLIPBOARD_STATE") or "data") == "data"
    if is_data and not PAUSED.exists() and not PRIVATE.exists():
        os.execvp("cliphist", ["cliphist", "store"])


def pipe(command, data):
    return subprocess.run(command, input=data, stdout=subprocess.PIPE, check=True).stdout


def decode(entry):
    return pipe(["cliphist", "decode", entry], b"")


def copy(entry):
    data = decode(entry)
    if not data:
        sys.exit(1)
    subprocess.run(["wl-copy"], input=data, check=True)


def delete(entry):
    subprocess.run(["cliphist", "delete"], input=f"{entry}\t".encode(), check=True)


def thumbnail(entry):
    from base64 import b64encode

    image = pipe(["magick", "-", "-thumbnail", "128x128", "png:-"], decode(entry))
    print(b64encode(image).decode(), end="")


def main():
    match sys.argv[1:]:
        case ["store", *_]:
            store()
        case ["pause", *_]:
            PAUSED.touch()
        case ["resume", *_]:
            PAUSED.unlink(missing_ok=True)
        case ["status", *_]:
            print("paused" if PAUSED.exists() else "active")
        case ["copy", entry, *_] if entry.isdecimal():
            copy(entry)
        case ["delete", entry, *_] if entry.isdecimal():
            delete(entry)
        case ["thumbnail", entry, *_] if entry.isdecimal():
            thumbnail(entry)
        case _:
            sys.exit(1)


if __name__ == "__main__":
    try:
        main()
    except subprocess.CalledProcessError as error:
        sys.exit(error.returncode)
