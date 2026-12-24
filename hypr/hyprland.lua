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

hl.env("XDG_SESSION_TYPE", "wayland", true)

hl.config({
    xwayland = {
        force_zero_scaling = true,
    },
})

hl.on("hyprland.start", function()
    hl.exec_cmd("gsettings set org.gnome.desktop.wm.preferences button-layout ':close'")
    hl.exec_cmd(("hyprctl setcursor %s %d"):format(cursor_theme, cursor_size))
    hl.exec_cmd(("for i in $(seq 20); do echo 'Xft.dpi: %d' | xrdb -merge 2>/dev/null && break; sleep 0.5; done")
        :format(math.floor(96 * laptop_scale + 0.5)))
end)

require("appearance")
require("animations")
require("input")
require("binds")
require("windows")
