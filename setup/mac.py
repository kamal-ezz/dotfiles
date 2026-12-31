from pathlib import Path

from common import REPO, command_available, record_failure, run

QVIEW = Path("/Applications/qView.app")


def default_image_viewer():
    if not QVIEW.is_dir() or not command_available("swift", "the default image viewer"):
        return
    if not run("swift", REPO / "macos/default_image_viewer.swift", QVIEW):
        record_failure()
