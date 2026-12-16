local mainMod = "SUPER"

local terminal    = "ghostty"
local fileManager = "dolphin"
local shell       = 'qs ipc call desktop toggle '
-- Through the default browser's desktop entry, so flags kept in a local copy
-- of it (~/.local/share/applications) apply here too.
local browser     = 'uwsm app -- "$(xdg-settings get default-web-browser)"'
local screenshot  = "$HOME/.config/hypr/screenshot.sh"
local brightness  = "$HOME/.config/hypr/brightness.sh"
local nightlight  = "$HOME/.config/hypr/nightlight.sh"
local volume      = "$HOME/.config/hypr/volume.sh"
local dnd         = "$HOME/.config/hypr/dnd.sh"
local session     = "$HOME/.config/hypr/session.sh"

-- Core applications & session
hl.bind(mainMod .. " + T",         hl.dsp.exec_cmd(terminal))
hl.bind(mainMod .. " + B",         hl.dsp.exec_cmd(browser))
hl.bind(mainMod .. " + F",         hl.dsp.exec_cmd(fileManager))
hl.bind(mainMod .. " + SPACE",     hl.dsp.exec_cmd(shell .. "start"))
hl.bind(mainMod .. " + SHIFT + W", hl.dsp.exec_cmd(shell .. "wallpaper"))
hl.bind(mainMod .. " + SHIFT + V", hl.dsp.exec_cmd(shell .. "clipboard"))
hl.bind(mainMod .. " + L",         hl.dsp.exec_cmd("loginctl lock-session"))
hl.bind(mainMod .. " + M",         hl.dsp.exec_cmd(session .. " logout"))

-- Window management
hl.bind(mainMod .. " + Q",         hl.dsp.window.close())
hl.bind(mainMod .. " + V",         hl.dsp.window.float({ action = "toggle" }))
hl.bind(mainMod .. " + C",         hl.dsp.window.center())
hl.bind(mainMod .. " + P",         hl.dsp.window.pseudo())
hl.bind(mainMod .. " + SHIFT + P", hl.dsp.window.pin())
hl.bind(mainMod .. " + J",         hl.dsp.layout("togglesplit"))
hl.bind("F11",                     hl.dsp.window.fullscreen())

hl.bind(mainMod .. " + N",         hl.dsp.exec_cmd("makoctl dismiss"))
hl.bind(mainMod .. " + SHIFT + N", hl.dsp.exec_cmd("makoctl dismiss --all"))
hl.bind(mainMod .. " + D",         hl.dsp.exec_cmd(dnd .. " toggle"))
hl.bind(mainMod .. " + W",         hl.dsp.exec_cmd(nightlight .. " toggle"))

-- Arrows: focus, SHIFT moves the window, CTRL resizes it.
local resizeStep = 40
local arrows = {
    left  = { -resizeStep, 0 },
    right = {  resizeStep, 0 },
    up    = { 0, -resizeStep },
    down  = { 0,  resizeStep },
}
for direction, delta in pairs(arrows) do
    hl.bind(mainMod .. " + " .. direction,         hl.dsp.focus({ direction = direction }))
    hl.bind(mainMod .. " + SHIFT + " .. direction, hl.dsp.window.move({ direction = direction }))
    hl.bind(mainMod .. " + CTRL + " .. direction,  hl.dsp.window.resize({ x = delta[1], y = delta[2], relative = true }), { repeating = true })
end

-- Workspaces 1–10
for i = 1, 10 do
    local key = i % 10
    hl.bind(mainMod .. " + " .. key,         hl.dsp.focus({ workspace = i }))
    hl.bind(mainMod .. " + SHIFT + " .. key, hl.dsp.window.move({ workspace = i }))
end

hl.bind(mainMod .. " + Tab",         hl.dsp.focus({ workspace = "e+1" }))
hl.bind(mainMod .. " + SHIFT + Tab", hl.dsp.focus({ workspace = "e-1" }))

hl.bind(mainMod .. " + S",        hl.dsp.workspace.toggle_special("scratchpad"))
hl.bind(mainMod .. " + CTRL + S", hl.dsp.window.move({ workspace = "special:scratchpad" }))

-- Mouse workspace cycle & drag/resize
hl.bind(mainMod .. " + mouse_down", hl.dsp.focus({ workspace = "e+1" }))
hl.bind(mainMod .. " + mouse_up",   hl.dsp.focus({ workspace = "e-1" }))
hl.bind(mainMod .. " + mouse:272",  hl.dsp.window.drag(),   { mouse = true })
hl.bind(mainMod .. " + mouse:273",  hl.dsp.window.resize(), { mouse = true })

-- Hardware audio, brightness, and media keys (active on lock screen too)
hl.bind("XF86AudioRaiseVolume",  hl.dsp.exec_cmd(volume .. " up"),       { locked = true, repeating = true })
hl.bind("XF86AudioLowerVolume",  hl.dsp.exec_cmd(volume .. " down"),     { locked = true, repeating = true })
hl.bind("XF86AudioMute",         hl.dsp.exec_cmd(volume .. " mute"),     { locked = true })
hl.bind("XF86AudioMicMute",      hl.dsp.exec_cmd(volume .. " mic-mute"), { locked = true })
hl.bind("XF86MonBrightnessUp",                 hl.dsp.exec_cmd(brightness .. " up"),     { locked = true, repeating = true })
hl.bind("XF86MonBrightnessDown",               hl.dsp.exec_cmd(brightness .. " down"),   { locked = true, repeating = true })
hl.bind("SHIFT + XF86MonBrightnessUp",         hl.dsp.exec_cmd(brightness .. " up 1"),   { locked = true, repeating = true })
hl.bind("SHIFT + XF86MonBrightnessDown",       hl.dsp.exec_cmd(brightness .. " down 1"), { locked = true, repeating = true })
hl.bind(mainMod .. " + XF86MonBrightnessUp",   hl.dsp.exec_cmd(nightlight .. " cooler"), { locked = true, repeating = true })
hl.bind(mainMod .. " + XF86MonBrightnessDown", hl.dsp.exec_cmd(nightlight .. " warmer"), { locked = true, repeating = true })

hl.bind("XF86AudioNext",  hl.dsp.exec_cmd("playerctl next"),       { locked = true })
hl.bind("XF86AudioPause", hl.dsp.exec_cmd("playerctl play-pause"), { locked = true })
hl.bind("XF86AudioPlay",  hl.dsp.exec_cmd("playerctl play-pause"), { locked = true })
hl.bind("XF86AudioPrev",  hl.dsp.exec_cmd("playerctl previous"),   { locked = true })

-- Screenshots (the IdeaPad screenshot key sends Super + Shift + S)
hl.bind("Print",                   hl.dsp.exec_cmd(screenshot .. " area"))
hl.bind("SHIFT + Print",           hl.dsp.exec_cmd(screenshot .. " full"))
hl.bind(mainMod .. " + SHIFT + S", hl.dsp.exec_cmd(screenshot .. " area"))
