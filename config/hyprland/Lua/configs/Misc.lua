-- Hyprland wiki resources
-- See https://wiki.hyprland.org/Configuring/Master-Layout/
-- See https://wiki.hyprland.org/Configuring/Variables/#misc

hl.config({
    master = {
        new_status = "master",
        mfact = 0.5,
    },
    general = {
        allow_tearing = true,
    },
    dwindle = {
        preserve_split = true,
    },
    xwayland = {
        enabled = true,
        force_zero_scaling = true,
    },
    render = {
        direct_scanout = 0,
    },
    misc = {
        disable_hyprland_logo = true,
        disable_splash_rendering = true,
        force_default_wallpaper = 0,
        vrr = 0,
        mouse_move_enables_dpms = false,
        key_press_enables_dpms = false,
        enable_swallow = true,
        swallow_regex = "^(kitty)$",
        mouse_move_focuses_monitor = true,
        initial_workspace_tracking = 1,
        middle_click_paste = false,
        on_focus_under_fullscreen = true,
    },
    layers = {
        layers_hog_keyboard_focus = true,
    }
})
