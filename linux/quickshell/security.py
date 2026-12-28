import json
import os
import re
import shutil
import subprocess
import sys
import time
from glob import glob
from pathlib import Path

HOME = Path.home()
RUNTIME = Path(os.environ["XDG_RUNTIME_DIR"])
STATE = Path(os.environ.get("XDG_STATE_HOME") or HOME / ".local/state")
PRIVATE = RUNTIME / "moonlight-private"
VAULT = RUNTIME / "moonlight-vault"
CIPHER = Path(os.environ.get("XDG_DATA_HOME") or HOME / ".local/share") / "moonlight-vault"
ADVISORIES = STATE / "moonlight/advisories.json"
UPDATES = STATE / "arch-update"


def run(*command, quiet=False):
    output = subprocess.DEVNULL if quiet else None
    return subprocess.run(command, stdout=output, stderr=output).returncode == 0


def read(*command):
    return subprocess.run(command, stdout=subprocess.PIPE, text=True).stdout.strip()


def read_file(path):
    try:
        return Path(path).read_text()
    except OSError:
        return ""


def set_privacy_mode(flag):
    return subprocess.run(["makoctl", "mode", flag, "private"], stdout=subprocess.DEVNULL).returncode == 0


def toggle_privacy():
    if PRIVATE.exists():
        if not set_privacy_mode("-r"):
            sys.exit(1)
        PRIVATE.unlink()
    else:
        PRIVATE.touch()
        if not set_privacy_mode("-a"):
            PRIVATE.unlink()
            sys.exit(1)
    sys.exit(0 if run("qs", "ipc", "call", "desktop", "refresh", "privacy") else 1)


def privacy_status():
    if not PRIVATE.exists():
        return "off"
    if "private" not in read("makoctl", "mode").splitlines():
        set_privacy_mode("-a")
    return "on"


def camera_status():
    statuses = glob("/sys/class/video4linux/*/device/../power/runtime_status")
    awake = any(read_file(status).strip() not in ("", "suspended") for status in statuses)
    return "on" if awake and run("fuser", "-s", *glob("/dev/video*"), quiet=True) else "off"


def firewall_status():
    state = read("systemctl", "is-active", "ufw.service")
    enabled = re.search(r"^ENABLED=yes$", read_file("/etc/ufw/ufw.conf"), flags=re.M | re.I)
    return "disabled" if state == "active" and not enabled else state


def apparmor_status():
    if read_file("/sys/module/apparmor/parameters/enabled").strip() == "Y":
        return f"Kernel on · {read('systemctl', 'is-active', 'apparmor.service')}"
    if run("systemctl", "is-enabled", "--quiet", "apparmor.service", quiet=True):
        if re.search(r"lsm=.*apparmor", read_file("/etc/default/limine")):
            return "Reboot pending"
    return "Disabled"


def vault_status():
    if os.path.ismount(VAULT):
        return "Unlocked"
    if not shutil.which("gocryptfs"):
        return "gocryptfs missing"
    return "Locked" if (CIPHER / "gocryptfs.conf").is_file() else "Not created"


def update_status():
    timer = read("systemctl", "--user", "is-active", "arch-update.timer")
    if timer != "active":
        return f"Timer {timer}"
    pending = UPDATES / "last_updates_check"
    if not read_file(UPDATES / "last_updates_check_time") or not pending.is_file():
        return "Not checked"
    count = len([line for line in read_file(pending).splitlines() if line])
    return f"{count} waiting" if count else "Up to date"


def advisory_status():
    try:
        found = json.loads(ADVISORIES.read_text())
        fixable = len({name for names in found["fixable"].values() for name in names})
        waiting = len(found["open"])
    except (OSError, ValueError, KeyError, TypeError, AttributeError):
        return "Pending"
    if fixable:
        return f"{fixable} with a fix · {waiting} without"
    return f"{waiting} affected · no fixes yet" if waiting else "None known"


def last_check():
    if not ADVISORIES.exists():
        return "Pending"
    return time.strftime("%d %b %H:%M", time.localtime(ADVISORIES.stat().st_mtime))


def status():
    return {
        "firewall": firewall_status(),
        "aa": apparmor_status(),
        "vault": vault_status(),
        "idle": read("systemctl", "--user", "is-active", "hypridle.service"),
        "updates": update_status(),
        "last": last_check(),
        "advisories": advisory_status(),
    }


def open_vault():
    if not os.path.ismount(VAULT):
        CIPHER.mkdir(parents=True, exist_ok=True)
        VAULT.mkdir(parents=True, exist_ok=True)
        if not (CIPHER / "gocryptfs.conf").is_file():
            print("Create a private vault. Save the recovery key separately and securely.", flush=True)
            if not run("gocryptfs", "-init", str(CIPHER)):
                sys.exit(1)
            input("Press Enter once the recovery key is stored safely. ")
        if not run("gocryptfs", "-idle", "15m", str(CIPHER), str(VAULT)):
            sys.exit(1)
    run("dolphin", str(VAULT))


def lock_vault():
    if os.path.ismount(VAULT) and not run("fusermount3", "-u", str(VAULT)):
        run("notify-send", "Vault still open", "Close files and windows using the vault and retry.")


def main():
    os.umask(0o077)
    os.environ["PATH"] += f":{HOME}/.local/lib/dotfiles"
    match sys.argv[1:]:
        case ["privacy", *_]:
            toggle_privacy()
        case ["privacy-status", *_]:
            print(privacy_status())
        case ["camera", *_]:
            print(camera_status())
        case ["status", *_]:
            print(json.dumps(status(), ensure_ascii=False))
        case ["vault", *_]:
            open_vault()
        case ["lock", *_]:
            lock_vault()
        case ["firewall", *_]:
            sys.exit(0 if run("sudo", "/usr/bin/ufw", "status", "verbose") else 1)
        case _:
            sys.exit(2)


if __name__ == "__main__":
    main()
