import argparse
import io
import sys

from common import ON_MACOS, Results, fail, report_results
from links import check_sources, link_configs, preview_links, prune_links
from mpv import fetch_mpv_scripts
from switch_theme import refresh_theme


def parse_arguments():
    parser = argparse.ArgumentParser(prog="setup", description="Install these dotfiles.")
    parser.add_argument("--check", action="store_true", help="preview the changes without making them")
    if not ON_MACOS:
        desktop = parser.add_mutually_exclusive_group()
        desktop.add_argument("--hyprland", dest="desktop", action="store_const", const="hyprland")
        desktop.add_argument("--kde", dest="desktop", action="store_const", const="kde")
    return parser.parse_args()


def ask_desktop():
    answers = {"1": "hyprland", "hyprland": "hyprland", "2": "kde", "kde": "kde", "plasma": "kde"}
    while True:
        try:
            answer = input("Choose desktop [1] Hyprland or [2] KDE Plasma: ")
        except EOFError:
            sys.exit(1)
        if answer.strip().lower() in answers:
            return answers[answer.strip().lower()]
        print("Enter 1 or 2.")


def macos_steps():
    from mac import default_image_viewer, load_zsh_theme

    return [
        refresh_theme,
        prune_links,
        lambda: link_configs(False),
        load_zsh_theme,
        fetch_mpv_scripts,
        default_image_viewer,
    ]


def linux_steps(hyprland):
    import defaults
    import login_screen
    import packages
    import services
    import theme

    return [
        lambda: packages.install_packages(hyprland),
        packages.link_renamed_commands,
        packages.install_yt_dlp,
        packages.install_node_lts,
        packages.install_bun,
        services.enable_system_services,
        defaults.login_shell,
        refresh_theme,
        prune_links,
        lambda: link_configs(hyprland),
        *([theme.install_wallpapers] if hyprland else []),
        theme.theme_kde_apps,
        theme.theme_gtk_apps,
        fetch_mpv_scripts,
        defaults.default_browser,
        defaults.default_player,
        defaults.default_pdf_reader,
        *(
            [
                defaults.vscode_password_store,
                services.enable_session_services,
                login_screen.login_screen,
                login_screen.remove_sddm,
            ]
            if hyprland
            else [login_screen.enable_plasma_login]
        ),
    ]


def preview(hyprland):
    preview_links(hyprland)
    prune_links(check=True)
    if ON_MACOS:
        from mac import load_zsh_theme

        load_zsh_theme(check=True)


def main():
    arguments = parse_arguments()
    desktop = None if ON_MACOS else arguments.desktop or ("hyprland" if arguments.check else ask_desktop())
    hyprland = desktop == "hyprland"

    check_sources(hyprland)
    if arguments.check:
        preview(hyprland)
    elif not Results.failures:
        for step in macos_steps() if ON_MACOS else linux_steps(hyprland):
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
