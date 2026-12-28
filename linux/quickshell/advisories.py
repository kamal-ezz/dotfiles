"""Match Arch security issues to installed packages without uploading package lists."""

import json
import os
import subprocess
import urllib.request
from pathlib import Path

FEED = "https://security.archlinux.org/issues/all.json"


def installed():
    output = subprocess.run(["pacman", "-Q"], capture_output=True, text=True, check=True).stdout
    return dict(line.split() for line in output.splitlines())


def older(version, fixed):
    result = subprocess.run(["vercmp", version, fixed], capture_output=True, text=True, check=True)
    return int(result.stdout) < 0


def match(issues, packages):
    fixable, waiting = {}, set()
    for issue in issues:
        if issue["status"] == "Not affected":
            continue
        for name in issue["packages"]:
            if name not in packages:
                continue
            if not issue["fixed"]:
                waiting.add(name)
            elif older(packages[name], issue["fixed"]):
                fixable.setdefault(issue["name"], []).append(name)
    fixed = {name for names in fixable.values() for name in names}
    return {"fixable": fixable, "open": sorted(waiting - fixed)}


def main():
    state = Path(os.environ.get("XDG_STATE_HOME", Path.home() / ".local/state")) / "moonlight"
    state.mkdir(mode=0o700, parents=True, exist_ok=True)
    cache = state / "advisories.json"
    with urllib.request.urlopen(FEED, timeout=25) as response:
        issues = json.load(response)
    if not issues:
        raise ValueError("Empty Arch issue feed")
    current = match(issues, installed())
    try:
        seen = set(json.loads(cache.read_text())["fixable"])
    except (OSError, ValueError, KeyError, TypeError):
        seen = set()
    new = sorted({name for issue, names in current["fixable"].items() if issue not in seen for name in names})
    if new:
        subprocess.run(["notify-send", "Security fixes available", f"Update {', '.join(new)}"], check=True)
    tmp = cache.with_suffix(".tmp")
    tmp.write_text(json.dumps(current))
    tmp.replace(cache)


if __name__ == "__main__":
    main()
