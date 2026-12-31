import argparse
import io
import sys

from common import ON_MACOS, Results, fail, report_results
from links import check_sources, link_configs, preview_links, prune_links
from mpv import fetch_mpv_scripts


def parse_arguments():
    parser = argparse.ArgumentParser(prog="setup", description="Install these dotfiles.")
    parser.add_argument("--check", action="store_true", help="preview the changes without making them")
    return parser.parse_args()


def macos_steps():
    from mac import default_image_viewer

    return [
        prune_links,
        link_configs,
        fetch_mpv_scripts,
        default_image_viewer,
    ]


def linux_steps():
    import defaults
    import fonts
    import ghostty
    import icons
    import packages
    import starship

    return [
        packages.install_packages,
        fonts.install_font,
        starship.install_starship,
        ghostty.install_ghostty,
        packages.install_yt_dlp,
        packages.install_node_lts,
        packages.install_bun,
        prune_links,
        link_configs,
        icons.install_icons_and_cursor,
        fetch_mpv_scripts,
        defaults.default_terminal,
        defaults.default_browser,
        defaults.default_player,
        defaults.default_pdf_reader,
    ]


def preview():
    preview_links()
    prune_links(check=True)


def main():
    arguments = parse_arguments()
    check_sources()
    if arguments.check:
        preview()
    elif not Results.failures:
        for step in macos_steps() if ON_MACOS else linux_steps():
            try:
                step()
            except OSError as error:
                fail(error)
    report_results()


if __name__ == "__main__":
    if isinstance(sys.stdout, io.TextIOWrapper):
        sys.stdout.reconfigure(line_buffering=True)
    try:
        main()
    except KeyboardInterrupt:
        sys.exit(130)
