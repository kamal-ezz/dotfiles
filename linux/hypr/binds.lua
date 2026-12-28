local mainMod = "SUPER"

local terminal    = "ghostty"
local fileManager = "dolphin"
local shell       = 'qs ipc call desktop toggle '
local browser     = 'uwsm app -- "$(xdg-settings get default-web-browser)"'
local screenshot  = "$HOME/.config/hypr/screenshot.py"
local brightness  = "$HOME/.config/hypr/brightness.py"
local nightlight  = "$HOME/.config/hypr/nightlight.py"
local volume      = "$HOME/.config/hypr/volume.py"
local dnd         = "$HOME/.config/hypr/dnd.py"
local session     = "$HOME/.config/hypr/session.py"

hl.bind(mainMod .. " + T",         hl.dsp.exec_cmd(terminal), { description = "Open terminal" })
hl.bind(mainMod .. " + B",         hl.dsp.exec_cmd(browser), { description = "Open browser" })
hl.bind(mainMod .. " + F",         hl.dsp.exec_cmd(fileManager), { description = "Open Dolphin" })
hl.bind(mainMod .. " + SPACE",     hl.dsp.exec_cmd(shell .. "start"), { description = "Application launcher" })
hl.bind(mainMod .. " + W",         hl.dsp.exec_cmd(shell .. "wallpaper"), { description = "Wallpaper" })
hl.bind(mainMod .. " + SHIFT + V", hl.dsp.exec_cmd(shell .. "clipboard"), { description = "Clipboard history" })
hl.bind(mainMod .. " + L",         hl.dsp.exec_cmd("loginctl lock-session"), { description = "Lock session" })
hl.bind(mainMod .. " + M",         hl.dsp.exec_cmd(session .. " logout"), { description = "Log out" })

hl.bind(mainMod .. " + Q",         hl.dsp.window.close(), { description = "Close window" })
hl.bind(mainMod .. " + V",         hl.dsp.window.float({ action = "toggle" }), { description = "Toggle floating" })
hl.bind(mainMod .. " + C",         hl.dsp.window.center(), { description = "Center window" })
hl.bind(mainMod .. " + P",         hl.dsp.window.pseudo(), { description = "Toggle pseudotiling" })
hl.bind(mainMod .. " + SHIFT + P", hl.dsp.window.pin(), { description = "Pin floating window" })
hl.bind(mainMod .. " + J",         hl.dsp.layout("togglesplit"), { description = "Toggle split direction" })
hl.bind("F11",                     hl.dsp.window.fullscreen(), { description = "Fullscreen" })

hl.bind(mainMod .. " + N",         hl.dsp.exec_cmd("makoctl dismiss"), { description = "Dismiss notification" })
hl.bind(mainMod .. " + SHIFT + N", hl.dsp.exec_cmd("makoctl dismiss --all"), { description = "Dismiss all notifications" })
hl.bind(mainMod .. " + D",         hl.dsp.exec_cmd(dnd .. " toggle"), { description = "Do not disturb" })
hl.bind(mainMod .. " + SHIFT + W", hl.dsp.exec_cmd(nightlight .. " toggle"), { description = "Night light" })

local resizeStep = 40
local arrows = {
  left  = { -resizeStep, 0 },
  right = {  resizeStep, 0 },
  up    = { 0, -resizeStep },
  down  = { 0,  resizeStep },
}
for direction, delta in pairs(arrows) do
  hl.bind(mainMod .. " + " .. direction,         hl.dsp.focus({ direction = direction }), { description = "Focus window" })
  hl.bind(mainMod .. " + SHIFT + " .. direction, hl.dsp.window.move({ direction = direction }), { description = "Move window" })
  hl.bind(mainMod .. " + CTRL + " .. direction,  hl.dsp.window.resize({ x = delta[1], y = delta[2], relative = true }), { repeating = true, description = "Resize window" })
end

for i = 1, 10 do
  local key = i % 10
  hl.bind(mainMod .. " + " .. key,         hl.dsp.focus({ workspace = i }), { description = "Switch workspace" })
  hl.bind(mainMod .. " + SHIFT + " .. key, hl.dsp.window.move({ workspace = i }), { description = "Move to workspace" })
end

hl.bind(mainMod .. " + Tab",         hl.dsp.focus({ workspace = "e+1" }), { description = "Next occupied workspace" })
hl.bind(mainMod .. " + SHIFT + Tab", hl.dsp.focus({ workspace = "e-1" }), { description = "Previous occupied workspace" })

hl.bind(mainMod .. " + S",        hl.dsp.workspace.toggle_special("scratchpad"), { description = "Toggle scratchpad" })
hl.bind(mainMod .. " + CTRL + S", hl.dsp.window.move({ workspace = "special:scratchpad" }), { description = "Send to scratchpad" })

hl.bind(mainMod .. " + mouse_down", hl.dsp.focus({ workspace = "e+1" }), { description = "Next occupied workspace" })
hl.bind(mainMod .. " + mouse_up",   hl.dsp.focus({ workspace = "e-1" }), { description = "Previous occupied workspace" })
hl.bind(mainMod .. " + mouse:272",  hl.dsp.window.drag(),   { mouse = true, description = "Drag window" })
hl.bind(mainMod .. " + mouse:273",  hl.dsp.window.resize(), { mouse = true, description = "Resize window" })

hl.bind("XF86AudioRaiseVolume",  hl.dsp.exec_cmd(volume .. " up"),       { locked = true, repeating = true, description = "Raise volume" })
hl.bind("XF86AudioLowerVolume",  hl.dsp.exec_cmd(volume .. " down"),     { locked = true, repeating = true, description = "Lower volume" })
hl.bind("XF86AudioMute",         hl.dsp.exec_cmd(volume .. " mute"),     { locked = true, description = "Mute audio" })
hl.bind("XF86AudioMicMute",      hl.dsp.exec_cmd(volume .. " mic-mute"), { locked = true, description = "Mute microphone" })
hl.bind("XF86MonBrightnessUp",                 hl.dsp.exec_cmd(brightness .. " up"),     { locked = true, repeating = true, description = "Increase brightness" })
hl.bind("XF86MonBrightnessDown",               hl.dsp.exec_cmd(brightness .. " down"),   { locked = true, repeating = true, description = "Decrease brightness" })
hl.bind("SHIFT + XF86MonBrightnessUp",         hl.dsp.exec_cmd(brightness .. " up 1"),   { locked = true, repeating = true, description = "Fine brightness up" })
hl.bind("SHIFT + XF86MonBrightnessDown",       hl.dsp.exec_cmd(brightness .. " down 1"), { locked = true, repeating = true, description = "Fine brightness down" })
hl.bind(mainMod .. " + XF86MonBrightnessUp",   hl.dsp.exec_cmd(nightlight .. " cooler"), { locked = true, repeating = true, description = "Cooler display" })
hl.bind(mainMod .. " + XF86MonBrightnessDown", hl.dsp.exec_cmd(nightlight .. " warmer"), { locked = true, repeating = true, description = "Warmer display" })

hl.bind("XF86AudioNext",  hl.dsp.exec_cmd("playerctl next"),       { locked = true, description = "Next track" })
hl.bind("XF86AudioPause", hl.dsp.exec_cmd("playerctl play-pause"), { locked = true, description = "Play or pause" })
hl.bind("XF86AudioPlay",  hl.dsp.exec_cmd("playerctl play-pause"), { locked = true, description = "Play or pause" })
hl.bind("XF86AudioPrev",  hl.dsp.exec_cmd("playerctl previous"),   { locked = true, description = "Previous track" })

hl.bind("Print",                   hl.dsp.exec_cmd(screenshot .. " area"), { description = "Capture region" })
hl.bind("SHIFT + Print",           hl.dsp.exec_cmd(screenshot .. " full"), { description = "Capture screen" })
hl.bind(mainMod .. " + SHIFT + S", hl.dsp.exec_cmd(screenshot .. " area"), { description = "Capture region" })

local capture = "$HOME/.config/hypr/capture.py "
hl.bind("SUPER + E", hl.dsp.exec_cmd(terminal .. " -e yazi"), { description = "Open Yazi" })
hl.bind("SUPER + A", hl.dsp.exec_cmd(shell .. "overview"), { description = "Workspace overview" })
hl.bind("SUPER + slash", hl.dsp.exec_cmd(shell .. "shortcuts"), { description = "Keyboard shortcuts" })
hl.bind("SUPER + SHIFT + R", hl.dsp.exec_cmd(capture .. "record"), { description = "Start or stop region recording" })
hl.bind("SUPER + SHIFT + C", hl.dsp.exec_cmd(capture .. "color"), { description = "Copy pixel color" })

local switching = false
local function cycle()
  switching = true
  hl.exec_cmd("qs ipc call desktop cycle")
end
hl.bind("ALT + Tab", cycle, { description = "Cycle recent windows" })
for _, alt in ipairs({ "Alt_L", "Alt_R" }) do
  hl.bind(alt, function()
    if switching then
      switching = false
      hl.exec_cmd("qs ipc call desktop accept")
    end
  end, { release = true, non_consuming = true, ignore_mods = true })
end

local launcher = "python3 $HOME/.config/fuzzel/launcher.py "
hl.bind("SUPER + R", hl.dsp.exec_cmd(launcher .. "windows"), { description = "Search open windows" })
hl.bind("SUPER + SHIFT + F", hl.dsp.exec_cmd(launcher .. "files"), { description = "Search files and folders" })
hl.bind("SUPER + equal", hl.dsp.exec_cmd(launcher .. "calc"), { description = "Calculate and convert units" })
hl.bind("SUPER + period", hl.dsp.exec_cmd(launcher .. "emoji"), { description = "Copy emoji" })

hl.bind("SUPER + SHIFT + U", hl.dsp.exec_cmd("python3 $HOME/.config/quickshell/security.py privacy"), { description = "Toggle privacy mode" })
