hl.config({
    input = {
        kb_layout  = "us,ara",
        kb_options = "grp:alt_shift_toggle",

        repeat_delay = 300,
        repeat_rate  = 35,

        follow_mouse = 2,
        sensitivity  = 0,

        touchpad = {
            natural_scroll       = false,
            disable_while_typing = true,
            tap_to_click         = true,
        },
    },

    binds = {
        workspace_back_and_forth         = true,
        hide_special_on_workspace_change = true,
        movefocus_cycles_fullscreen      = true,
    },
})

hl.gesture({
    fingers   = 3,
    direction = "horizontal",
    action    = "workspace",
})
