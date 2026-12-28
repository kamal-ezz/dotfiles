import re
import sys
from pathlib import Path

PALETTE = Path(__file__).parent.parent / "themes/nebula-drift.txt"
HEX = r"([0-9A-Fa-f]{6}(?:[0-9A-Fa-f]{2})?)"
FORMS = [
    re.compile(rf"#{HEX}\b"),
    re.compile(rf"\brgba?\({HEX}\)"),
    re.compile(rf"=\s*(?=[0-9]*[A-Fa-f]){HEX}\s*$"),
]
TERMINAL = re.compile(r"\b38;2;(\d{1,3});(\d{1,3});(\d{1,3})\b")


def without_alpha(digits, path):
    return digits[-6:] if path.endswith(".qml") else digits[:6]


def main(paths):
    palette = set(re.findall(r"^\w+\s+#([0-9a-f]{6})$", PALETTE.read_text(), re.M))
    strays = 0
    for path in paths:
        try:
            lines = Path(path).read_text().splitlines()
        except (OSError, UnicodeDecodeError):
            continue
        for number, line in enumerate(lines, 1):
            for form in FORMS:
                for match in form.finditer(line):
                    if without_alpha(match.group(1), path).lower() not in palette:
                        print(f"{path}:{number}: {match.group(0).strip('= ')} is not in nebula-drift.txt")
                        strays += 1
            for match in TERMINAL.finditer(line):
                if "".join(f"{int(part):02x}" for part in match.groups()) not in palette:
                    print(f"{path}:{number}: {match.group(0)} is not in nebula-drift.txt")
                    strays += 1
    return 1 if strays else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
