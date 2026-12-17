hl.window_rule({
    name  = "suppress-maximize-events",
    match = { class = ".*" },

    suppress_event = "maximize",
})

hl.window_rule({
    name  = "fix-xwayland-drags",
    match = {
        class      = "^$",
        title      = "^$",
        xwayland   = true,
        float      = true,
        fullscreen = false,
        pin        = false,
    },

    no_focus = true,
})

hl.window_rule({
    name  = "tiled-no-shadow",
    match = { float = false },

    no_shadow = true,
})

hl.window_rule({
    name  = "move-hyprland-run",
    match = { class = "hyprland-run" },

    move  = "20 monitor_h-120",
    float = true,
})

hl.window_rule({
    name  = "file-chooser-dialog",
    match = { class = "^org\\.freedesktop\\.impl\\.portal\\.desktop\\.gtk$" },

    float  = true,
    center = true,
})

hl.window_rule({
    name  = "dolphin-progress-dialog",
    match = {
        class = "^org\\.kde\\.dolphin$",
        title = "^(Copying|Moving|Deleting|Progress Dialog|File Already Exists)",
    },

    float  = true,
    center = true,
})

hl.window_rule({
    name  = "auth-dialogs",
    match = { class = "^(org\\.kde\\.polkit-kde-authentication-agent-1|pinentry-.*)$" },

    float  = true,
    center = true,
})

hl.window_rule({
    name  = "picture-in-picture",
    match = { title = "^Picture[- ]in[- ]Picture$" },

    float             = true,
    pin               = true,
    keep_aspect_ratio = true,
    size              = "480 270",
    move              = "monitor_w-window_w-16 monitor_h-window_h-16",
})

hl.layer_rule({
    name  = "slurp-no-anim",
    match = { namespace = "^selection$" },

    no_anim = true,
})

hl.layer_rule({
    name  = "translucent-blur",
    match = { namespace = "^(moonlight-bar|launcher|notifications|menu-.*)$" },

    blur         = true,
    ignore_alpha = 0.5,
})

-- GTK dialogs can restore a height larger than the space below the bar.
-- Correct initial placement once, leaving subsequent manual moves alone.
local function fitFloatingWindow(window)
    if not window.mapped or not window.floating or (window.fullscreen or 0) ~= 0 then return end
    local monitor = window.monitor
    if not monitor then return end

    -- Monitor dimensions are physical pixels, window geometry is logical.
    local pixels = monitor.transform % 2 == 1 and monitor.width or monitor.height
    local height = math.floor(pixels / monitor.scale + 0.5)
    local margin = 10 -- outer gap plus window border
    local top = monitor.y + monitor.reserved.top + margin
    local bottom = monitor.y + height - monitor.reserved.bottom - margin
    if bottom <= top then return end

    local size, at = window.size, window.at
    local target = "address:" .. window.address
    local h = math.min(size.y, bottom - top)
    if h < size.y then
        hl.dispatch(hl.dsp.window.resize({ window = target, x = size.x, y = h, relative = false }))
    end
    local y = math.max(top, math.min(at.y, bottom - h))
    if y ~= at.y then
        hl.dispatch(hl.dsp.window.move({ window = target, x = at.x, y = y, relative = false }))
    end
end

hl.on("window.open", function(window)
    hl.timer(function() fitFloatingWindow(window) end, { timeout = 100, type = "oneshot" })
end)

-- Give each fullscreen window an empty workspace, and return it on exit.
local fullscreenOrigin = {}

local function moveWindow(window, workspace)
    hl.dispatch(hl.dsp.window.move({
        workspace = workspace,
        window = "address:" .. window.address,
        follow = window.workspace.active,
    }))
end

local function updateFullscreenWorkspace(window)
    if not window or ((window.fullscreen or 0) < 2 and not fullscreenOrigin[window.address]) then
        return
    end

    -- A move can trigger fullscreen events of its own. Wait until Hyprland
    -- has finished mapping the window or applying the fullscreen change.
    hl.timer(function()
        local workspace = window.workspace
        if not window.mapped or not workspace or workspace.special then
            return
        end

        local address = window.address
        local origin = fullscreenOrigin[address]
        local fullscreen = window.fullscreen >= 2
        if fullscreen and not origin then
            local source = workspace.addressable_name
            moveWindow(window, "emptym")
            if window.workspace.addressable_name ~= source then
                fullscreenOrigin[address] = source
            end
        elseif not fullscreen and origin then
            fullscreenOrigin[address] = nil
            moveWindow(window, origin)
        end
    end, { timeout = 1, type = "oneshot" })
end

hl.on("window.open", updateFullscreenWorkspace)
hl.on("window.fullscreen", updateFullscreenWorkspace)

hl.on("window.close", function(window)
    local address = window and window.address
    local origin = fullscreenOrigin[address]
    if not origin then
        return
    end

    fullscreenOrigin[address] = nil
    if window.workspace and window.workspace.active and window.workspace.windows <= 1 then
        hl.dispatch(hl.dsp.focus({ workspace = origin }))
    end
end)

-- Check all displays after the fullscreen workspace moves have settled.
-- Only act on transitions so the manual toggle still works during fullscreen.
local fullscreenVisible
local pendingDnd = false
local function updateFullscreenDnd()
    if pendingDnd then return end
    pendingDnd = true
    hl.timer(function()
        pendingDnd = false
        local visible = false
        for _, window in ipairs(hl.get_windows()) do
            if window.mapped and (window.fullscreen or 0) >= 2
                and window.workspace and window.workspace.visible then
                visible = true
                break
            end
        end
        if visible ~= fullscreenVisible then
            fullscreenVisible = visible
            hl.exec_cmd("$HOME/.config/hypr/dnd.sh fullscreen-" .. (visible and "on" or "off"))
        end
    end, { timeout = 100, type = "oneshot" })
end

for _, event in ipairs({
    "config.reloaded", "hyprland.start", "window.open", "window.close",
    "window.fullscreen", "window.move_to_workspace", "workspace.active",
    "workspace.special_active", "workspace.move_to_monitor", "monitor.layout_changed",
}) do
    hl.on(event, updateFullscreenDnd)
end
