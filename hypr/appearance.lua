local colors = {
    base     = "rgb(0a0420)",
    surface1 = "rgb(32225f)",
    accent   = "rgb(7c9bff)",
    crust_60 = "rgba(04010f99)",
    crust_33 = "rgba(04010f55)",
}

hl.config({
    general = {
        gaps_in  = 3,
        gaps_out = 8,

        border_size = 2,

        col = {
            active_border   = colors.accent,
            inactive_border = colors.surface1,
        },

        resize_on_border = true,
        allow_tearing    = false,
        layout           = "dwindle",

        snap = {
            enabled     = true,
            window_gap  = 10,
            monitor_gap = 10,
        },
    },

    decoration = {
        rounding       = 6,
        rounding_power = 2,

        dim_special = 0.25,

        shadow = {
            enabled        = true,
            range          = 24,
            render_power   = 3,
            color          = colors.crust_60,
            color_inactive = colors.crust_33,
        },

        blur = {
            enabled           = true,
            size              = 4,
            passes            = 2,
            new_optimizations = true,
            ignore_opacity    = true,
            vibrancy          = 0.15,
            popups            = false,
        },
    },

    dwindle = {
        preserve_split = true,
    },

    layers = {
        allow_new_top_layers_over_existing_fullscreen = true,
    },

    misc = {
        disable_splash_rendering   = true,
        disable_hyprland_logo      = true,
        force_default_wallpaper    = 0,
        background_color           = colors.base,
        font_family                = "JetBrainsMono Nerd Font",

        vrr                        = 2,

        key_press_enables_dpms     = true,
        mouse_move_enables_dpms    = false,

        allow_session_lock_restore = true,
        close_special_on_empty     = true,
    },

    render = {
        direct_scanout = 2,
    },

    cursor = {
        inactive_timeout  = 5,
        hide_on_key_press = true,
    },

    ecosystem = {
        no_update_news  = true,
        no_donation_nag = true,
    },

    debug = {
        vfr = true,
    },
})
