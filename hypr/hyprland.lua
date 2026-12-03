local cursor_theme = "breeze_cursors"
local cursor_size = 24

hl.monitor({
    output   = "eDP-1",
    mode     = "preferred",
    position = "auto",
    scale    = 1.2,
})

hl.monitor({
    output   = "",
    mode     = "preferred",
    position = "auto",
    scale    = "auto",
})

hl.env("XDG_SESSION_TYPE", "wayland", true)
hl.env("XCURSOR_THEME", cursor_theme)
hl.env("XCURSOR_SIZE", tostring(cursor_size))
hl.env("HYPRCURSOR_SIZE", tostring(cursor_size))
hl.env("STEAM_FORCE_DESKTOPUI_SCALING", "1.25")

hl.config({
    xwayland = {
        force_zero_scaling = true,
    },
})

-- waybar, hyprpaper, hypridle, hyprsunset, hyprpolkitagent and cliphist run as
-- systemd user services (enabled by setup.sh).
hl.on("hyprland.start", function()
    hl.exec_cmd(("hyprctl setcursor %s %d"):format(cursor_theme, cursor_size))
end)

require("appearance")
require("animations")
require("input")
require("binds")
require("windows")
