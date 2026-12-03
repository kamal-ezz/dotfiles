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
    name  = "gsimplecal-popup",
    match = { class = "gsimplecal" },

    float = true,
    move  = "monitor_w*0.5-window_w*0.5 38",
})

hl.window_rule({
    name  = "wiremix-popup",
    match = { class = "^wiremix$" },

    float = true,
    size  = "560 240",
    move  = "monitor_w-window_w-8 38",
})

hl.window_rule({
    name  = "bluetui-popup",
    match = { class = "^bluetui$" },

    float = true,
    size  = "1000 420",
    move  = "monitor_w*0.5-window_w*0.5 monitor_h*0.5-window_h*0.5",
})

hl.window_rule({
    name  = "move-hyprland-run",
    match = { class = "hyprland-run" },

    move  = "20 monitor_h-120",
    float = true,
})

hl.window_rule({
    name  = "file-chooser-dialog",
    match = { class = "^org\\.freedesktop\\.impl\\.portal\\.desktop\\.(kde|gtk)$" },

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
    match = { class = "^(hyprpolkitagent|pinentry-.*)$" },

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
    match = { namespace = "^(waybar|launcher|clipboard|notifications|menu-.*)$" },

    blur         = true,
    ignore_alpha = 0.5,
})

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
