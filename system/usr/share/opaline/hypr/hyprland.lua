-- Opaline: system Hyprland config.
-- Don't edit this file on an installed system; it's replaced on every update.
-- Put your own tweaks in ~/.config/opaline/hypr/user.lua instead.

local HOME = os.getenv("HOME") or ""
local USER_DIR = HOME .. "/.config/opaline/hypr"
local SHELL_DIR = "/usr/share/opaline/shell"

-- What settings chose. opaline-apply writes this file from
-- ~/.config/opaline/settings.json and reloads us when it changes.
local state = { autoArrange = false, reduceTransparency = false, lite = false, vm = false, dark = false, displays = {}, input = {} }
do
    local ok, saved = pcall(dofile, USER_DIR .. "/state.lua")
    if ok and type(saved) == "table" then
        for k, v in pairs(saved) do state[k] = v end
    end
end
-- Settings > Mouse and Keyboard; anything missing keeps its default
local input = { speed = 0, accel = true, mouseNatural = false, touchpadNatural = true, scroll = 1, smooth = true,
    leftHanded = false, tap = true, ignoreWhileTyping = true, cursor = 24, repeatDelay = 500, repeatRate = 30, layout = "us" }
for k, v in pairs(type(state.input) == "table" and state.input or {}) do input[k] = v end

-- Night Light in a virtual machine tints the screen with a shader (see the
-- shell's NightLight.qml). A reload would drop it, so pick up the one in use
-- from where the shell left its name.
local function night_shader()
    local f = io and io.open((os.getenv("XDG_RUNTIME_DIR") or "/tmp") .. "/opaline/night-current")
    if not f then return "" end
    local path = f:read("l") or ""
    f:close()
    return path:match("^/[%w/._-]+%.frag$") or ""
end

hl.monitor({ output = "", mode = "preferred", position = "auto", scale = "auto" })
-- screens someone picked a resolution or size for in Settings > Display
for output, d in pairs(state.displays or {}) do
    hl.monitor({ output = output, mode = d.mode or "preferred", position = "auto", scale = d.scale or "auto" })
end

hl.env("XCURSOR_THEME", "Opaline-Delta")
hl.env("XCURSOR_SIZE", tostring(input.cursor))
hl.env("QT_QPA_PLATFORM", "wayland;xcb")
hl.env("QT_QPA_PLATFORMTHEME", "gtk3")
hl.env("GDK_BACKEND", "wayland,x11")
hl.env("MOZ_ENABLE_WAYLAND", "1")
hl.env("ELECTRON_OZONE_PLATFORM_HINT", "auto")

hl.config({
    general = {
        -- airy: windows breathe, nothing touches the bars
        gaps_in = 8,
        gaps_out = 18,
        border_size = 0,
        resize_on_border = true,
        layout = "dwindle",
    },
    decoration = {
        screen_shader = night_shader(),
        rounding = 20,
        rounding_power = 2.4,
        shadow = {
            enabled = not state.lite,
            range = 46,
            render_power = 2,
            offset = "0 18",
            color = 0x2a1c3e68,
            color_inactive = 0x181c3e68,
        },
        blur = {
            enabled = not state.reduceTransparency,
            -- frost on real GPUs; plain kawase when the CPU is doing the drawing
            variant = state.lite and 0 or 1,
            size = state.lite and 7 or 12,
            passes = state.lite and 2 or 3,
            noise = 0,
            contrast = 1.0,
            brightness = 1.0,
            vibrancy = 0.32,
            vibrancy_darkness = 0.0,
            popups = true,
            xray = false,
        },
    },
    animations = { enabled = true },
    dwindle = { preserve_split = true },
    misc = {
        force_default_wallpaper = 0,
        disable_hyprland_logo = true,
        disable_splash_rendering = true,
        focus_on_activate = true,
        -- what shows for the moment before the wallpaper is drawn: the
        -- wallpaper's own base colour, so logging in doesn't flash black
        background_color = state.dark and 0xff0e1520 or 0xffeef2f6,
    },
    ecosystem = { no_update_news = true, no_donation_nag = true },
    -- the delta cursors are plain XCursor, so skip the hyprcursor lookup
    -- and in VMs the cursor has to be drawn in software to show up at all
    cursor = { no_hardware_cursors = state.vm, enable_hyprcursor = false },
    input = {
        kb_layout = input.layout,
        repeat_delay = input.repeatDelay,
        repeat_rate = input.repeatRate,
        follow_mouse = 1,
        sensitivity = input.speed,
        accel_profile = input.accel and "adaptive" or "flat",
        left_handed = input.leftHanded,
        natural_scroll = input.mouseNatural,
        scroll_factor = input.scroll,
        -- smooth scrolling off: every wheel turn arrives as plain notches,
        -- so apps step instead of glide
        emulate_discrete_scroll = input.smooth and 1 or 2,
        touchpad = {
            natural_scroll = input.touchpadNatural,
            tap_to_click = input.tap,
            disable_while_typing = input.ignoreWhileTyping,
            scroll_factor = input.scroll,
        },
    },
})

-- Motion: springs everywhere, so things settle instead of stop.
hl.curve("glide", { type = "bezier", points = { { 0.22, 1 }, { 0.36, 1 } } })
hl.curve("drift", { type = "bezier", points = { { 0.4, 0 }, { 0.2, 1 } } })
hl.curve("bubble", { type = "spring", mass = 1, stiffness = 210, damping = 19 })
hl.animation({ leaf = "global", enabled = true, speed = 8, bezier = "glide" })
hl.animation({ leaf = "windowsIn", enabled = true, speed = 4.4, spring = "bubble", style = "popin 92%" })
hl.animation({ leaf = "windowsOut", enabled = true, speed = 2.2, bezier = "drift", style = "popin 94%" })
hl.animation({ leaf = "windowsMove", enabled = true, speed = 4.6, spring = "bubble" })
hl.animation({ leaf = "fade", enabled = true, speed = 3, bezier = "glide" })
hl.animation({ leaf = "layers", enabled = true, speed = 3.6, bezier = "glide", style = "fade" })
hl.animation({ leaf = "workspaces", enabled = true, speed = 3.4, bezier = "glide", style = "slidefade 12%" })

-- Everything the shell draws is frosted glass. The compositor does the blur;
-- ignore_alpha keeps soft shadows from getting blurred into grey halos.
hl.layer_rule({
    name = "opaline-glass",
    match = { namespace = "^opaline-(topbar|dock|toasts|settings|grid|switcher|clipboard|emoji|polkit|installer|widgets)$" },
    blur = true,
    ignore_alpha = 0.4,
})
hl.layer_rule({
    name = "opaline-no-anim",
    match = { namespace = "^opaline-(settings|grid|wallpaper|edge)$" },
    no_anim = true,
})

-- Free-floating by default, the way the mockup looks. Auto-arrange (in
-- Settings) switches this rule off so Hyprland tiles windows into place.
local floatAll = hl.window_rule({
    name = "opaline-float-all",
    match = { class = ".*" },
    float = true,
    center = true,
})
floatAll:set_enabled(not state.autoArrange)

-- Rules only touch new windows, so flipping the switch also sorts out the
-- ones already open: tile them all, or let them all float again.
hl.on("config.reloaded", function()
    local action = state.autoArrange and "unset" or "set"
    for _, w in ipairs(hl.get_windows() or {}) do
        if w.mapped and not w.hidden and w.floating == state.autoArrange then
            pcall(hl.dispatch, hl.dsp.window.float({ action = action, window = w }))
        end
    end
end)

hl.window_rule({
    name = "opaline-calculator-size",
    match = { class = "^org\\.gnome\\.Calculator$" },
    size = "318 460",
})

hl.on("hyprland.start", function()
    hl.exec_cmd("hyprctl setcursor Opaline-Delta " .. math.floor(input.cursor))
    -- hand our environment to systemd first, then start the session target:
    -- portals, idle and the polkit agent hang off it as services
    hl.exec_cmd("dbus-update-activation-environment --systemd --all && systemctl --user start opaline-session.target")
    hl.exec_cmd("qs -p " .. SHELL_DIR)
end)

-- Keys. SUPER does the app grid; everything else is muscle memory from elsewhere.
local mod = "SUPER"
local ipc = function(target, fn) return hl.dsp.exec_cmd("qs -p " .. SHELL_DIR .. " ipc call " .. target .. " " .. fn) end

hl.bind(mod .. " + SUPER_L", ipc("grid", "toggle"), { release = true })
hl.bind(mod .. " + SPACE", ipc("grid", "toggle"))
hl.bind(mod .. " + COMMA", ipc("settings", "toggle"))
hl.bind(mod .. " + I", ipc("settings", "open"))
hl.bind(mod .. " + RETURN", hl.dsp.exec_cmd("ptyxis --new-window"))
hl.bind(mod .. " + E", hl.dsp.exec_cmd("nautilus --new-window"))
hl.bind(mod .. " + Q", hl.dsp.window.close())
hl.bind(mod .. " + F", hl.dsp.window.fullscreen())
hl.bind(mod .. " + V", hl.dsp.window.float({ action = "toggle" }))
hl.bind(mod .. " + L", ipc("lock", "lock"))
hl.bind(mod .. " + SHIFT + E", hl.dsp.exec_cmd("hyprctl dispatch 'hl.dsp.exit()'"))
hl.bind(mod .. " + SHIFT + V", ipc("clipboard", "toggle"))
hl.bind(mod .. " + PERIOD", ipc("emoji", "toggle"))

-- Alt+Tab: the shell keeps the order and draws the strip; letting go of Alt
-- switches (the shell sees that itself; this release bind is a backup)
hl.bind("ALT + TAB", ipc("switcher", "next"), { repeating = true })
hl.bind("ALT + SHIFT + TAB", ipc("switcher", "prev"), { repeating = true })
hl.bind("ALT + ALT_L", ipc("switcher", "commit"), { release = true })
hl.bind("PRINT", hl.dsp.exec_cmd("opaline-screenshot area"))
hl.bind("SHIFT + PRINT", hl.dsp.exec_cmd("opaline-screenshot screen"))
-- the same on Super+S, for the many laptops with no Print Screen key
hl.bind(mod .. " + S", hl.dsp.exec_cmd("opaline-screenshot area"))
hl.bind(mod .. " + SHIFT + S", hl.dsp.exec_cmd("opaline-screenshot screen"))

-- Super+arrows: snap a floating window to the left or right half, fill the
-- screen, or put it back where it was. Tiled windows (auto-arrange on) trade
-- places with their neighbour instead, and up/down maximize and restore.
local GAP_OUT, GAP_IN = 18, 8
local before_snap = {} -- window address -> { x, y, w, h } from before its first snap

local function pair(v)
    if type(v) == "table" then return v.x or v[1] or 0, v.y or v[2] or 0 end
    return 0, 0
end

-- the part of the monitor windows may use: its logical size, minus the top
-- bar and anything else that reserved an edge
local function work_area(mon)
    local scale = (mon.scale and mon.scale > 0) and mon.scale or 1
    local w, h = mon.width / scale, mon.height / scale
    if (mon.transform or 0) % 2 == 1 then w, h = h, w end
    local r = type(mon.reserved) == "table" and mon.reserved or {}
    -- left, top, right, bottom, the same order hyprctl prints
    local left, top = r.left or r[1] or 0, r.top or r[2] or 0
    local right, bottom = r.right or r[3] or 0, r.bottom or r[4] or 0
    return mon.x + left, mon.y + top, w - left - right, h - top - bottom
end

local function place(win, x, y, w, h)
    hl.dispatch(hl.dsp.window.resize({ x = math.floor(w), y = math.floor(h), window = win }))
    hl.dispatch(hl.dsp.window.move({ x = math.floor(x), y = math.floor(y), window = win }))
end

local function snap(dir)
    local win = hl.get_active_window()
    if not win or not win.monitor then return end

    if not win.floating then
        if dir == "left" or dir == "right" then
            hl.dispatch(hl.dsp.window.move({ direction = dir }))
        else
            hl.dispatch(hl.dsp.window.fullscreen({ mode = "maximized", action = dir == "up" and "set" or "unset" }))
        end
        return
    end
    -- a full-screen window has nowhere to snap to
    if win.fullscreen and win.fullscreen ~= 0 then return end

    local key = win.address
    if dir == "down" then
        local was = before_snap[key]
        if was then
            before_snap[key] = nil
            place(win, was.x, was.y, was.w, was.h)
        end
        return
    end

    if not before_snap[key] then
        local x, y = pair(win.at)
        local w, h = pair(win.size)
        before_snap[key] = { x = x, y = y, w = w, h = h }
    end

    local ax, ay, aw, ah = work_area(win.monitor)
    local y, h = ay + GAP_OUT, ah - 2 * GAP_OUT
    if dir == "up" then
        place(win, ax + GAP_OUT, y, aw - 2 * GAP_OUT, h)
    else
        local half = (aw - 2 * GAP_OUT - GAP_IN) / 2
        local x = dir == "left" and ax + GAP_OUT or ax + GAP_OUT + half + GAP_IN
        place(win, x, y, half, h)
    end
end

hl.on("window.close", function(win)
    if win and win.address then before_snap[win.address] = nil end
end)

-- Minimize. Apps ask with their own button (patches/hyprland lets them), the
-- dock can ask, and Super+M asks for the window you're in. The window waits out
-- of sight on a special workspace, and anything that activates it again (its
-- dock icon, Alt+Tab, a notification) brings it back to whichever workspace
-- you're on, in the same spot.
local TUCKED = "minimized"

local function tucked(win)
    return win ~= nil and win.workspace ~= nil and win.workspace.name == "special:" .. TUCKED
end

local function tuck(win)
    if not win or tucked(win) then return end
    local was = win.workspace
    hl.dispatch(hl.dsp.window.move({ workspace = "special:" .. TUCKED, window = win, follow = false }))
    -- hand focus to whatever you used before it, or to the empty desktop
    local next_up
    for _, w in ipairs(was and hl.get_workspace_windows(was) or {}) do
        if w.address ~= win.address and w.mapped and not w.hidden
            and (not next_up or w.focus_history_id < next_up.focus_history_id) then
            next_up = w
        end
    end
    if next_up then
        hl.dispatch(hl.dsp.focus({ window = next_up }))
    elseif was then
        hl.dispatch(hl.dsp.focus({ workspace = was.name }))
    end
end

local function bring_back(win)
    if not tucked(win) then return end
    local mon = win.monitor or hl.get_active_monitor()
    local here = hl.get_active_workspace(mon)
    if not here or here.special then return end
    hl.dispatch(hl.dsp.window.move({ workspace = here.name, window = win, follow = false }))
    -- activating it may have opened the hidden workspace; shut it again
    local open = hl.get_active_special_workspace(mon)
    if open and open.name == "special:" .. TUCKED then
        hl.dispatch(hl.dsp.workspace.toggle_special(TUCKED))
    end
    hl.dispatch(hl.dsp.focus({ window = win }))
end

hl.on("window.minimize", function(win, minimize)
    if minimize then tuck(win) else bring_back(win) end
end)
hl.on("window.active", function(win)
    if tucked(win) then bring_back(win) end
end)
hl.bind(mod .. " + M", function() tuck(hl.get_active_window()) end)

-- A new resolution (Settings > Display) comes in as a config reload. Floating
-- windows keep their old spot, which can leave them off-center or hanging off
-- a smaller screen. When a screen changes size, recenter the window you're in
-- (Settings, nearly always) and pull back any that no longer fit.
-- Each reload starts a fresh Lua state, so the sizes from last time live in
-- a file: one "name WxH@scale" line per screen.
local SIZES_FILE = (os.getenv("XDG_RUNTIME_DIR") or "/tmp") .. "/opaline-screen-sizes"

local function read_sizes()
    local sizes = {}
    local f = io and io.open(SIZES_FILE)
    if not f then return sizes end
    for name, size in f:read("a"):gmatch("(%S+) (%S+)") do sizes[name] = size end
    f:close()
    return sizes
end

local function write_sizes(sizes)
    local f = io and io.open(SIZES_FILE, "w")
    if not f then return end
    for name, size in pairs(sizes) do f:write(name, " ", size, "\n") end
    f:close()
end

local function fits(win, ax, ay, aw, ah)
    local x, y = pair(win.at)
    local w, h = pair(win.size)
    return x >= ax and y >= ay and x + w <= ax + aw and y + h <= ay + ah
end

local function center(win, ax, ay, aw, ah)
    local w, h = pair(win.size)
    w, h = math.min(w, aw - 2 * GAP_OUT), math.min(h, ah - 2 * GAP_OUT)
    place(win, ax + (aw - w) / 2, ay + (ah - h) / 2, w, h)
end

local function tidy_floating()
    local resized, before, now = {}, read_sizes(), {}
    for _, mon in ipairs(hl.get_monitors() or {}) do
        local size = string.format("%dx%d@%.2f", mon.width or 0, mon.height or 0, mon.scale or 1)
        if before[mon.name] and before[mon.name] ~= size then resized[mon.name] = true end
        now[mon.name] = size
    end
    write_sizes(now)
    local active = hl.get_active_window()
    for _, win in ipairs(hl.get_windows() or {}) do
        local mon = win.monitor
        if win.mapped and not win.hidden and win.floating and mon
            and not (win.fullscreen and win.fullscreen ~= 0) then
            local ax, ay, aw, ah = work_area(mon)
            local mine = resized[mon.name] and active and active.address == win.address
            if mine or not fits(win, ax, ay, aw, ah) then
                before_snap[win.address] = nil
                center(win, ax, ay, aw, ah)
            end
        end
    end
end

hl.on("hyprland.start", tidy_floating)
hl.on("config.reloaded", function() pcall(tidy_floating) end)

for _, dir in ipairs({ "left", "right", "up", "down" }) do
    hl.bind(mod .. " + " .. dir, function() snap(dir) end)
    hl.bind(mod .. " + ALT + " .. dir, hl.dsp.focus({ direction = dir }))
end
for i = 1, 9 do
    hl.bind(mod .. " + " .. i, hl.dsp.focus({ workspace = i }))
    hl.bind(mod .. " + SHIFT + " .. i, hl.dsp.window.move({ workspace = i }))
end
hl.bind(mod .. " + mouse:272", hl.dsp.window.drag(), { mouse = true })
hl.bind(mod .. " + mouse:273", hl.dsp.window.resize(), { mouse = true })

hl.gesture({ fingers = 3, direction = "horizontal", action = "workspace" })

local media = { locked = true, repeating = true }
hl.bind("XF86AudioRaiseVolume", hl.dsp.exec_cmd("wpctl set-volume -l 1 @DEFAULT_AUDIO_SINK@ 5%+ && opaline-sound audio-volume-change"), media)
hl.bind("XF86AudioLowerVolume", hl.dsp.exec_cmd("wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%- && opaline-sound audio-volume-change"), media)
hl.bind("XF86AudioMute", hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle && opaline-sound audio-volume-change"), media)
hl.bind("XF86MonBrightnessUp", hl.dsp.exec_cmd("brightnessctl -e4 -n2 set 5%+"), media)
hl.bind("XF86MonBrightnessDown", hl.dsp.exec_cmd("brightnessctl -e4 -n2 set 5%-"), media)
hl.bind("XF86AudioPlay", hl.dsp.exec_cmd("playerctl play-pause"), { locked = true })
hl.bind("XF86AudioPause", hl.dsp.exec_cmd("playerctl play-pause"), { locked = true })
hl.bind("XF86AudioNext", hl.dsp.exec_cmd("playerctl next"), { locked = true })
hl.bind("XF86AudioPrev", hl.dsp.exec_cmd("playerctl previous"), { locked = true })

-- Last word goes to the user.
pcall(dofile, USER_DIR .. "/user.lua")
