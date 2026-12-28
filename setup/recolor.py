import json
import os
import re
from functools import cache
from pathlib import Path

from common import CONFIG, REPO

DEFAULT = "nebula-drift"
CURRENT = CONFIG / "dotfiles/theme.json"
COPIES = CONFIG / "dotfiles/theme"
READS_CURRENT = {
    "shared/nvim",
    "linux/quickshell",
    "linux/hypr/battery.py",
    "linux/hypr/screenshot.py",
    "macos/kitty/tab_bar.py",
}
GHOSTTY_NAMES = {
    "foreground": "foreground",
    "background": "background",
    "selection_background": "selection-background",
    "cursor": "cursor-color",
    "cursor_text_color": "cursor-text",
}


def theme_file(name):
    return REPO / "themes" / f"{name}.txt"


def theme_names():
    return sorted(path.stem for path in (REPO / "themes").glob("*.txt"))


def active_theme():
    try:
        name = json.loads(CURRENT.read_text(encoding="utf-8"))["name"]
    except (OSError, ValueError, KeyError, TypeError):
        return DEFAULT
    return name if name in theme_names() else DEFAULT


def mix(start, end, amount):
    pairs = zip(bytes.fromhex(start[1:]), bytes.fromhex(end[1:]))
    return "#" + "".join(f"{round(a + (b - a) * amount):02x}" for a, b in pairs)


@cache
def read_theme(name):
    path = theme_file(name)
    colors = {}
    for number, line in enumerate(path.read_text(encoding="utf-8").splitlines(), 1):
        key, _, value = line.partition(" ")
        value = value.strip()
        if key == "syntax" or re.fullmatch("#[0-9a-f]{6}", value):
            colors[key] = value
        elif line.strip():
            raise ValueError(f"{path}:{number}: expected a name and a colour like #7c9bff")
    if name == DEFAULT:
        return colors

    missing = [key for key in read_theme(DEFAULT) if key not in colors and not key.startswith("diff_")]
    if missing:
        raise ValueError(f"{path}: missing {', '.join(missing)}")
    for diff, color in (("diff_red", colors["red"]), ("diff_green", colors["green"])):
        colors.setdefault(diff, mix(colors["base"], color, 0.1))
        colors.setdefault(f"{diff}_strong", mix(colors["base"], color, 0.25))
    return colors


def swap_hex(text, colors):
    swaps = {old[1:]: colors[name][1:] for name, old in read_theme(DEFAULT).items()}
    pattern = rf"(?<![0-9a-z])(0x|[0-9a-f]{{2}})?({'|'.join(swaps)})([0-9a-f]{{2}})?(?![0-9a-z])"
    return re.sub(pattern, lambda m: (m[1] or "") + swaps[m[2].lower()] + (m[3] or ""), text, flags=re.I)


def decimal(color):
    return tuple(str(part) for part in bytes.fromhex(color[1:]))


def swap_decimal(text, colors):
    swaps = {decimal(old): decimal(colors[name]) for name, old in read_theme(DEFAULT).items()}
    pattern = rf"(?<![\d.])(?:{'|'.join('[;,] ?'.join(old) for old in swaps)})(?![\d.])"

    def swap(match):
        separator = re.findall(r"\D+", match[0])[0]
        return separator.join(swaps[tuple(re.findall(r"\d+", match[0]))])

    return re.sub(pattern, swap, text)


def swap_terminal(text, colors):
    return re.sub(r"^((color\d+)\s+)(#\w+)$", lambda m: m[1] + colors.get(m[2], m[3]), text, flags=re.M)


def recolor(text, colors):
    return swap_terminal(swap_decimal(swap_hex(text, colors), colors), colors)


def ghostty_theme(colors):
    kitty = recolor((REPO / "shared/kitty/nebula-drift.conf").read_text(encoding="utf-8"), colors)
    lines = []
    for key, value in re.findall(r"^(\w+)\s+(#\w+)$", kitty, re.M):
        if key in GHOSTTY_NAMES:
            lines.append(f"{GHOSTTY_NAMES[key]} = {value}")
        elif key.startswith("color"):
            lines.append(f"palette = {key.removeprefix('color')}={value}")
    return "\n".join(lines)


def convert(data, colors):
    text = recolor(data.decode("utf-8", "surrogateescape"), colors)
    text = text.replace("theme = Nebula Drift", ghostty_theme(colors))
    syntax = colors.get("syntax", "ansi")
    text = text.replace("syntax-theme = ansi", f"syntax-theme = {syntax}")
    text = text.replace('--theme="ansi"', f'--theme="{syntax}"')
    return text.encode("utf-8", "surrogateescape")


def write_file(path, data, mode=0o644):
    path.parent.mkdir(parents=True, exist_ok=True)
    fresh = path.with_name(f".{path.name}.new")
    fresh.unlink(missing_ok=True)
    fresh.write_bytes(data)
    fresh.chmod(mode)
    fresh.replace(path)


def write_current(name):
    colors = {key: value for key, value in read_theme(name).items() if value.startswith("#")}
    current = {"name": name} if name == DEFAULT else {"name": name, **colors}
    write_file(CURRENT, f"{json.dumps(current, indent=2)}\n".encode())


def write_copies(name, sources):
    colors = read_theme(name)
    copied = set()
    if name == DEFAULT:
        return copied
    for source in set(sources) - READS_CURRENT:
        path = REPO / source
        files = [file for file in path.rglob("*") if file.is_file()] if path.is_dir() else [path]
        originals = {file: file.read_bytes() for file in files}
        converted = {file: convert(data, colors) for file, data in originals.items()}
        if converted != originals:
            copied.add(source)
            for file, data in converted.items():
                write_file(COPIES / file.relative_to(REPO), data, file.stat().st_mode & 0o555)
    return copied


def remove_copies_except(copied):
    keep = [COPIES / source for source in copied]
    for directory, _, files in os.walk(COPIES, topdown=False):
        for file in files:
            path = Path(directory, file)
            if path not in keep and not any(parent in keep for parent in path.parents):
                path.unlink()
        if not os.listdir(directory):
            os.rmdir(directory)


def source_for(source):
    copy = COPIES / source
    return copy if copy.exists() else REPO / source
