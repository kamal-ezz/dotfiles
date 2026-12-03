local colors = {
    base     = "rgb(1e1e2e)",
    surface1 = "rgb(45475a)",
    blue     = "rgb(89b4fa)",
    shadow   = "rgba(11111b99)",
    shadow_i = "rgba(11111b55)",
}

hl.config({
    general = {
        gaps_in  = 3,
        gaps_out = 8,

        border_size = 2,

        col = {
            active_border   = colors.blue,
            inactive_border = colors.surface1,
        },

        resize_on_border = false,
        allow_tearing    = false,
        layout           = "dwindle",

        snap = {
            enabled     = true,
            window_gap  = 10,
            monitor_gap = 10,
        },
    },

    decoration = {
        rounding       = 10,
        rounding_power = 2,

        dim_special = 0.25,

        -- Tiled windows get no shadow (see tiled-no-shadow in windows.lua).
        shadow = {
            enabled        = true,
            range          = 14,
            render_power   = 3,
            color          = colors.shadow,
            color_inactive = colors.shadow_i,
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

        -- VRR only in fullscreen: no desktop flicker.
        vrr                        = 2,

        key_press_enables_dpms     = true,
        mouse_move_enables_dpms    = false,

        -- Let a new hyprlock take over if the old one crashes.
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
