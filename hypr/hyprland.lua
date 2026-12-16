local cursor_theme = "breeze_cursors"
local cursor_size = 24
local laptop_scale = 1.2

hl.monitor({
    output   = "eDP-1",
    mode     = "preferred",
    position = "auto",
    scale    = laptop_scale,
})

hl.monitor({
    output   = "",
    mode     = "preferred",
    position = "auto",
    scale    = "auto",
})

-- The cursor is set in uwsm/env-hyprland, so it reaches every app and service
-- of the session, not only what Hyprland starts itself.
hl.env("XDG_SESSION_TYPE", "wayland", true)

-- X11 apps draw at their own scale rather than blurred up by Hyprland. They
-- read it from Xft.dpi (96 per 1x), set below.
hl.config({
    xwayland = {
        force_zero_scaling = true,
    },
})

-- UWSM starts the session services listed in setup.sh's enable_session_services.
hl.on("hyprland.start", function()
    -- GTK windows' title bars: only a close button. Helium uses the system
    -- title bar (none under Hyprland), as its own drew a step into the toolbar.
    hl.exec_cmd("gsettings set org.gnome.desktop.wm.preferences button-layout ':close'")
    hl.exec_cmd(("hyprctl setcursor %s %d"):format(cursor_theme, cursor_size))
    -- The laptop screen's scale for X11 apps (Steam: with its "Scale text and
    -- icons to match monitor settings" on). Retried until Xwayland is up.
    hl.exec_cmd(("for i in $(seq 20); do echo 'Xft.dpi: %d' | xrdb -merge 2>/dev/null && break; sleep 0.5; done")
        :format(math.floor(96 * laptop_scale + 0.5)))
end)

require("appearance")
require("animations")
require("input")
require("binds")
require("windows")
