import filecmp
import os
import shutil
import signal
import subprocess
import sys
import time
from glob import glob
from pathlib import Path

REPO = Path(__file__).resolve().parent.parent
HOME = Path.home()
CONFIG = HOME / ".config"
DATA = Path(os.environ.get("XDG_DATA_HOME") or HOME / ".local/share")
WALLPAPER = CONFIG / "hypr/current-wallpaper"
STAMP = time.strftime("%Y%m%d-%H%M%S")
ON_MACOS = sys.platform == "darwin"


class Results:
    failures = 0
    backups = []
    unavailable = []


def warn(message):
    print(message, file=sys.stderr)


def record_failure():
    Results.failures += 1


def fail(message):
    warn(message)
    record_failure()


def execute(command, **options):
    command = [str(part) for part in command]
    previous = signal.signal(signal.SIGINT, lambda *_: None)
    try:
        result = subprocess.run(command, encoding="utf-8", errors="replace", **options)
    except OSError as error:
        warn(f"{command[0]}: {error.strerror}")
        return subprocess.CompletedProcess(command, 127, "")
    finally:
        signal.signal(signal.SIGINT, previous)
    if result.returncode == -signal.SIGINT:
        raise KeyboardInterrupt
    return result


def run(*command, quiet=False, **options):
    if quiet:
        options.update(stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    return execute(command, **options).returncode == 0


def capture(*command, **options):
    return execute(command, stdout=subprocess.PIPE, **options).stdout.rstrip("\n")


def find_command(command):
    helpers = [
        "/usr/lib",
        "/usr/libexec",
        "/usr/libexec/kf6",
        *glob("/usr/lib/*/libexec"),
        "/usr/share/libpam-kwallet-common",
    ]
    return shutil.which(command) or shutil.which(command, path=os.pathsep.join(helpers))


def command_available(command, target):
    if find_command(command):
        return True
    warn(f"Skipping {target}: {command} is not installed")
    return False


def read_text(path):
    try:
        return Path(path).read_text(encoding="utf-8")
    except FileNotFoundError:
        return ""


def write_text(path, text):
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(text, encoding="utf-8")


def has_content(path):
    return path.exists() and path.stat().st_size > 0


def install_root(source, target):
    try:
        if filecmp.cmp(source, target, shallow=False):
            return
    except OSError:
        pass
    if run("sudo", "install", "-Dm644", "--", source, target):
        print(f"Installed {target}")
    else:
        record_failure()


def report_results():
    if Results.backups:
        print("\nMoved aside (delete once you have checked them):")
        for backup in Results.backups:
            print(f"  {backup}")
    if Results.unavailable:
        print(f"\nNot in your distro's repositories: {' '.join(Results.unavailable)}")
        print("Install the ones you want another way, then run setup again to link their configs.")
    if Results.failures:
        warn(f"\n{Results.failures} step(s) failed, see the messages above.")
        sys.exit(1)
