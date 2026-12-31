import os
import platform
import tempfile
from pathlib import Path

from common import HOME, add_to_path, capture, download, fail, run, warn

VERSION = "1.4.0"
SOURCE_URL = f"https://release.files.ghostty.org/{VERSION}/ghostty-{VERSION}.tar.gz"
SOURCE_SHA256 = "cb188ac6c3a8278d5fd7bfef15d8c017104c87f638b5560eb38024a71ae0f005"
ZIG_VERSION = "0.17.0"
ZIG_SHA256 = {
    "x86_64": "1cbe9df9f27e6b78d14ccbca43b6703a404ef79ef1c463de901d7f088d4e2026",
    "aarch64": "9e8d11661d4ae3bd57702a3832781e23ad151dde5798e16a5ccd503f65234ff8",
}
PREFIX = HOME / ".local"


def shrink_glslang(source):
    path = source / "pkg/glslang/build.zig"
    text = path.read_text(encoding="utf-8")
    flag = '        "-fno-sanitize=undefined",\n'
    if text.count(flag) != 1:
        warn(f"{path}: could not set the compiler flags")
        return False
    path.write_text(text.replace(flag, f'        "-Os",\n{flag}'), encoding="utf-8")
    return True


def build(directory):
    source = directory / f"ghostty-{VERSION}"
    machine = platform.machine()
    if machine not in ZIG_SHA256:
        warn(f"No Zig for {machine}")
        return False
    staged = directory / "staged"
    zig = f"zig-{machine}-linux-{ZIG_VERSION}"
    zig_url = f"https://ziglang.org/download/{ZIG_VERSION}/{zig}.tar.xz"
    return (
        download(zig_url, ZIG_SHA256[machine], directory)
        and download(SOURCE_URL, SOURCE_SHA256, directory)
        and shrink_glslang(source)
        and run(
            "systemd-run",
            "--user",
            "--scope",
            "--quiet",
            "--property=MemoryMax=60%",
            "--property=MemorySwapMax=0",
            "nice",
            "-n19",
            directory / zig / "zig",
            "build",
            f"-j{max(1, (os.cpu_count() or 1) // 3)}",
            "-p",
            PREFIX,
            "-fsys=fontconfig",
            "-fsys=freetype",
            "-fsys=harfbuzz",
            f"-Dversion-string={VERSION}",
            "-Doptimize=ReleaseFast",
            f"-Dinstalled-exe-path={PREFIX}/bin/ghostty",
            cwd=source,
            env={**os.environ, "ZIG_GLOBAL_CACHE_DIR": str(directory / "cache"), "DESTDIR": str(staged)},
        )
        and run("mkdir", "-p", PREFIX)
        and run("cp", "-rT", "--remove-destination", f"{staged}{PREFIX}", PREFIX)
    )


def install_ghostty():
    binary = PREFIX / "bin/ghostty"
    if not binary.exists() or f"Ghostty {VERSION}" not in capture(binary, "+version"):
        cache = Path(os.environ.get("XDG_CACHE_HOME") or HOME / ".cache")
        cache.mkdir(parents=True, exist_ok=True)
        print(f"Building Ghostty {VERSION}")
        with tempfile.TemporaryDirectory(prefix="ghostty.", dir=cache) as directory:
            if not build(Path(directory)):
                fail(f"Could not build Ghostty {VERSION}")
                return
        run("systemctl", "--user", "daemon-reload")
        run("busctl", "--user", "call", "org.freedesktop.DBus", "/", "org.freedesktop.DBus", "ReloadConfig")
        print(f"Installed Ghostty {VERSION}")
    add_to_path(binary.parent)
