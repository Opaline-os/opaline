-- Opaline: Hyprland for the login screen. Just enough compositor to draw the
-- greeter with real blur; no keybinds, no windows, gone once you log in.

local lite = os.getenv("OPALINE_LITE") == "1"
local vm = os.getenv("OPALINE_VM") == "1"

hl.monitor({ output = "", mode = "preferred", position = "auto", scale = "auto" })

hl.env("XCURSOR_THEME", "Opaline-Delta")
hl.env("XCURSOR_SIZE", "24")
hl.env("QT_QPA_PLATFORM", "wayland")

hl.config({
    general = { border_size = 0, gaps_in = 0, gaps_out = 0 },
    decoration = {
        rounding = 20,
        shadow = { enabled = false },
        blur = {
            enabled = true,
            variant = lite and 0 or 1,
            size = lite and 7 or 12,
            passes = lite and 2 or 3,
            noise = 0,
            vibrancy = 0.32,
        },
    },
    animations = { enabled = true },
    misc = {
        force_default_wallpaper = 0,
        disable_hyprland_logo = true,
        disable_splash_rendering = true,
        background_color = 0xffeef2f6,
    },
    ecosystem = { no_update_news = true, no_donation_nag = true },
    cursor = { no_hardware_cursors = vm, enable_hyprcursor = false },
    input = {
        kb_layout = "us",
        touchpad = { natural_scroll = true, tap_to_click = true },
    },
})

hl.layer_rule({
    name = "opaline-greeter-glass",
    match = { namespace = "^opaline-greeter-card$" },
    blur = true,
    ignore_alpha = 0.4,
})

hl.on("hyprland.start", function()
    hl.exec_cmd("hyprctl setcursor Opaline-Delta 24")
    -- when the greeter is done (someone logged in, or it crashed), so are we;
    -- greetd then starts the session, or shows us again
    hl.exec_cmd("qs -p /usr/share/opaline/shell/greeter.qml; hyprctl dispatch 'hl.dsp.exit()'")
end)
