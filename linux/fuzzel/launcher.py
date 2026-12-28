"""Fuzzel menus for Hyprland. Keep menu labels separate from commands and paths."""

import json
import re
import subprocess as sp
import sys
from pathlib import Path


def choose(title, labels, *options):
    rows = [str(label).replace("\n", " ").replace("\r", " ") for label in labels]
    if not rows:
        sp.run(["notify-send", title, "No entries found"])
        return None
    result = sp.run(
        ["fuzzel", "--dmenu", "--only-match", "--index", "--minimal-lines", "--prompt", title + "  ", *options],
        input="\n".join(rows) + "\n",
        stdout=sp.PIPE,
        text=True,
    )
    if result.returncode == 0 and result.stdout.strip().isdigit():
        index = int(result.stdout)
        if 0 <= index < len(rows):
            return index
    return None


def copy(text):
    sp.run(["wl-copy"], input=text, text=True, check=True)
    sp.run(["notify-send", "--", "Copied to clipboard", text[:100]])


def windows():
    clients = json.loads(sp.check_output(["hyprctl", "-j", "clients"]))
    clients = [w for w in clients if w["mapped"] and not w["hidden"]]
    clients.sort(key=lambda w: w["focusHistoryID"] if w["focusHistoryID"] >= 0 else len(clients))
    rows = [f"{w['workspace']['name']}   {w['class']}   ·   {w['title']}" for w in clients]
    index = choose("Windows", rows, "--counter", "--placeholder=Search by title or app…")
    if index is not None:
        address = clients[index]["address"]
        if re.fullmatch(r"0x[0-9a-fA-F]+", address):
            sp.run(["hyprctl", "dispatch", f'hl.dsp.focus({{ window = "address:{address}" }})'], check=True)


def files():
    home = Path.home()
    entries = sp.check_output(
        [
            "fd",
            "--color=never",
            "--type",
            "f",
            "--type",
            "d",
            "--print0",
            "--exclude",
            "node_modules",
            "--exclude",
            "target",
            "--exclude",
            "__pycache__",
        ],
        cwd=home,
    ).split(b"\0")
    paths = [p for p in entries if p]
    index = choose(
        "Files",
        (p.decode(errors="replace") for p in paths),
        "--counter",
        "--placeholder=Search your home folder…",
        "--width=72",
    )
    if index is not None:
        sp.run(["xdg-open", home / paths[index].decode(errors="surrogateescape")], check=True)


def calc():
    expression = ""
    while True:
        prompt = sp.run(
            [
                "fuzzel",
                "--dmenu",
                "--prompt-only=Calculate  ",
                "--search",
                expression,
                "--placeholder=125 * 1.2   or   90 km/h to m/s",
            ],
            stdout=sp.PIPE,
            text=True,
        )
        expression = prompt.stdout.strip()
        if prompt.returncode or not expression:
            return
        try:
            result = sp.run(
                ["qalc", "-t", "-m", "2000", "--", expression],
                timeout=4,
                stdin=sp.DEVNULL,
                capture_output=True,
                text=True,
            )
            answer = result.stdout.strip() if result.returncode == 0 else ""
        except sp.TimeoutExpired:
            answer = ""
        if not answer:
            sp.run(["notify-send", "Calculator", "Could not evaluate expression"])
            continue
        action = choose(
            "Result", [answer, "Edit expression"], "--mesg=" + expression, "--placeholder=Enter to copy the result"
        )
        if action == 0:
            copy(answer)
        if action != 1:
            return


def emoji():
    import gi

    gi.require_version("Gtk", "4.0")
    from gi.repository import Gio, GLib, Gtk

    Gtk.get_major_version()  # Register GTK's embedded emoji resources.
    raw = Gio.resources_lookup_data("/org/gtk/libgtk/emoji/en.data", 0)
    data = GLib.Variant.new_from_bytes(GLib.VariantType.new("a(aussasasu)"), raw, False)
    symbols, rows = [], []
    for points, name, _, keywords, _, _ in data.unpack():
        symbol = "".join(chr(p) for p in points if p)
        symbols.append(symbol)
        rows.append(f"{symbol}   {name}\t{' '.join(keywords)}")
    index = choose(
        "Emoji", rows, "--counter", "--with-nth=1", "--match-nth={1} {2}", "--placeholder=Search by name or keyword…"
    )
    if index is not None:
        copy(symbols[index])


if __name__ == "__main__":
    try:
        {"windows": windows, "files": files, "calc": calc, "emoji": emoji}[sys.argv[1]]()
    except (OSError, sp.CalledProcessError) as error:
        sp.run(["notify-send", "Launcher failed", str(error)])
        sys.exit(1)
