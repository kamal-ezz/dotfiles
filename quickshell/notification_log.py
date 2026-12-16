#!/usr/bin/env python3
"""Collect Mako history and handle notification actions under the same file lock."""

import fcntl
import json
import os
import subprocess
import sys
import time
from contextlib import contextmanager
from pathlib import Path

LOG = Path(os.environ.get("XDG_RUNTIME_DIR") or f"/run/user/{os.getuid()}") / "notification-log.json"
LIMIT = 50
# Notifications that aren't worth keeping: the volume and brightness bubbles.
SKIP_APPS = {"osd"}
# Hints that make a notification replace an earlier one from the same app.
STACK_HINTS = ("x-canonical-private-synchronous", "x-dunst-stack-tag")
# NotificationClosed reason: the app withdrew it, so it no longer applies.
CLOSED_BY_APP = 3


@contextmanager
def _locked():
    with open(f"{LOG}.lock", "a") as lock:
        fcntl.flock(lock, fcntl.LOCK_EX)
        yield


def _read():
    try:
        entries = json.loads(LOG.read_text())
    except (OSError, ValueError):
        return []
    return entries if isinstance(entries, list) else []


def _write(entries):
    temporary = LOG.with_suffix(".tmp")
    temporary.write_text(json.dumps(entries, ensure_ascii=False) + "\n")
    temporary.replace(LOG)


def change(update):
    """Apply update(entries) -> entries to the log, safely against the service."""
    with _locked():
        entries = update(_read())
        _write(entries)
    return entries


def _value(variant):
    """busctl's JSON wraps each variant as {"type": ..., "data": ...}."""
    return variant.get("data") if isinstance(variant, dict) else variant


def _entry(args):
    app, replaces, icon, summary, body, actions, hints, _timeout = args
    hints = {name: _value(v) for name, v in (hints or {}).items()}
    if app in SKIP_APPS or hints.get("transient"):
        return None, replaces
    tag = next((str(hints[h]) for h in STACK_HINTS if hints.get(h)), "")
    image = hints.get("image-path") or hints.get("image_path") or ""
    return {
        "app": app or "",
        "icon": icon or (image if isinstance(image, str) else ""),
        "desktop": hints.get("desktop-entry") or "",
        "summary": summary or "",
        "body": body or "",
        "urgency": hints.get("urgency", 1),
        "default_action": "default" in (actions or [])[::2],
        "tag": tag,
        "time": time.time(),
        "id": 0,
    }, replaces


def _store(entry, replaces):
    def update(entries):
        key = max((e["key"] for e in entries), default=0) + 1
        kept = []
        for old in entries:
            same = (replaces and old["id"] == replaces) or (
                entry["tag"] and old["tag"] == entry["tag"] and old["app"] == entry["app"]
            )
            if same:
                key = old["key"]  # An update keeps its place in the center's list.
            else:
                kept.append(old)
        entry["key"] = key
        return [entry, *kept][:LIMIT]

    change(update)


def _set_id(entry, notification_id):
    def update(entries):
        for e in entries:
            if e["key"] == entry["key"]:
                e["id"] = notification_id
        return entries

    change(update)


def _forget_id(notification_id):
    def update(entries):
        return [e for e in entries if e["id"] != notification_id]

    change(update)


def _owner():
    done = subprocess.run(
        [
            "busctl",
            "--user",
            "call",
            "org.freedesktop.DBus",
            "/org/freedesktop/DBus",
            "org.freedesktop.DBus",
            "GetNameOwner",
            "s",
            "org.freedesktop.Notifications",
        ],
        capture_output=True,
        text=True,
        check=False,
    )
    return done.stdout.split('"')[1] if done.returncode == 0 and '"' in done.stdout else None


def serve():
    owner = _owner()
    while owner is None:
        time.sleep(2)  # Mako isn't up yet.
        owner = _owner()
    monitor = subprocess.Popen(
        [
            "busctl",
            "--user",
            "monitor",
            "--json=short",
            "--match",
            "type='method_call',interface='org.freedesktop.Notifications',member='Notify'",
            # The reply carries the id mako gave the notification.
            "--match",
            f"type='method_return',sender='{owner}'",
            "--match",
            "type='signal',interface='org.freedesktop.Notifications',member='NotificationClosed'",
            # If mako restarts, it has a new bus name and new ids: exit, and
            # systemd starts the service again to follow the new one.
            "--match",
            "type='signal',member='NameOwnerChanged',arg0='org.freedesktop.Notifications'",
        ],
        stdout=subprocess.PIPE,
        text=True,
    )
    pending = {}  # (sender, serial) of a Notify call: its entry, until mako replies with the id
    for line in monitor.stdout:
        try:
            message = json.loads(line)
        except ValueError:
            continue
        kind = message.get("type")
        data = (message.get("payload") or {}).get("data") or []
        if kind == "method_call" and len(data) == 8:
            entry, replaces = _entry(data)
            if entry:
                _store(entry, replaces)
                pending[(message.get("sender"), message.get("cookie"))] = entry
        elif kind == "method_return":
            entry = pending.pop((message.get("destination"), message.get("reply_cookie")), None)
            if entry and data:
                _set_id(entry, data[0])
        elif kind == "signal" and message.get("member") == "NotificationClosed":
            if len(data) == 2 and data[1] == CLOSED_BY_APP:
                _forget_id(data[0])
        elif kind == "signal" and message.get("member") == "NameOwnerChanged":
            monitor.terminate()
            # Keep the history, but the old ids mean nothing to the new mako.
            change(lambda entries: [dict(e, id=0) for e in entries])
            return 1
        if len(pending) > 100:
            pending.clear()  # Calls that never got a reply.
    return monitor.wait()


def action(mode, key):
    entry = next((e for e in _read() if e["key"] == key), None)
    if not entry:
        return
    number = str(entry["id"])
    if mode == "dismiss" and entry["id"]:
        subprocess.run(["makoctl", "dismiss", "-n", number, "--no-history"])
    if mode == "open":
        if not (
            entry["id"]
            and entry["default_action"]
            and subprocess.run(["makoctl", "invoke", "-n", number, "default"]).returncode == 0
        ):
            names = {name.lower() for name in (entry["desktop"], entry["app"]) if name}
            clients = json.loads(subprocess.check_output(["hyprctl", "clients", "-j"]))
            target = next(
                (c for c in clients if c["class"].lower() in names or c["initialClass"].lower() in names), None
            )
            if not target:
                return
            subprocess.run(["hyprctl", "dispatch", f'hl.dsp.focus({{ window = "address:{target["address"]}" }})'])
    # By key: the service may have changed the entry since it was read (given
    # it mako's id), and it would no longer equal the copy read above.
    change(lambda entries: [e for e in entries if e["key"] != key])


if __name__ == "__main__":
    match sys.argv[1:]:
        case []:
            sys.exit(serve())
        case ["clear"]:
            subprocess.run(["makoctl", "dismiss", "--all", "--no-history"])
            change(lambda _: [])
        case ["dismiss" | "open" as mode, key]:
            action(mode, int(key))
        case _:
            sys.exit("Usage: notification_log.py [clear | dismiss KEY | open KEY]")
