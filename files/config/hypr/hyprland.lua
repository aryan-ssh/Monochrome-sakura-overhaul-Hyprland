-- Aesthetic Monochrome Sakura. Keybinds and rules started out as JaKooLit's Hyprland-Dots (GPL-3.0).
-- Put your own monitors, keyboard layout and changes in local.lua: it is read last and never overwritten.
-- Wiki: https://wiki.hypr.land/configuring/

local HOME        = os.getenv("HOME")
local hypr        = HOME .. "/.config/hypr"
local scripts     = hypr .. "/scripts"
local userScripts = hypr .. "/UserScripts"

local term  = "kitty"
local files = "thunar"

-- Read a file's lines; an unreadable file is just empty.
local function lines_of(path)
    local out, f = {}, io.open(path, "r")
    if f then
        for l in f:lines() do out[#out + 1] = l end
        f:close()
    end
    return out
end

------------------
---- MONITORS ----
------------------
hl.monitor({ output = "",      mode = "preferred",       position = "auto", scale = "auto" })

---------------------
---- ENVIRONMENT ----
---------------------
for _, e in ipairs({
    { "GDK_BACKEND", "wayland,x11,*" },
    { "QT_QPA_PLATFORM", "wayland;xcb" },
    { "CLUTTER_BACKEND", "wayland" },
    { "XDG_CURRENT_DESKTOP", "Hyprland" },
    { "XDG_SESSION_DESKTOP", "Hyprland" },
    { "XDG_SESSION_TYPE", "wayland" },
    { "QT_AUTO_SCREEN_SCALE_FACTOR", "1" },
    { "QT_WAYLAND_DISABLE_WINDOWDECORATION", "1" },
    { "QT_QPA_PLATFORMTHEME", "qt6ct" },
    { "GDK_SCALE", "1" },
    { "QT_SCALE_FACTOR", "1" },
    { "HYPRCURSOR_THEME", "Bibata-Modern-Ice" },
    { "HYPRCURSOR_SIZE", "24" },
    { "XCURSOR_THEME", "Bibata-Modern-Ice" },
    { "XCURSOR_SIZE", "24" },
    { "MOZ_ENABLE_WAYLAND", "1" },
    { "ELECTRON_OZONE_PLATFORM_HINT", "auto" },
    { "GSK_RENDERER", "ngl" },
}) do hl.env(e[1], e[2]) end

-------------------
---- AUTOSTART ----
-------------------
hl.on("hyprland.start", function()
    for _, cmd in ipairs({
        "dbus-update-activation-environment --systemd WAYLAND_DISPLAY XDG_CURRENT_DESKTOP",
        "systemctl --user import-environment WAYLAND_DISPLAY XDG_CURRENT_DESKTOP",
        userScripts .. "/LiveWallpaper.sh start",
        scripts .. "/Polkit.sh",
        "nm-applet --indicator",
        "swaync",
        "waybar",
        "qs -c overview",
        "hypridle",
        scripts .. "/Hyprsunset.sh init",
        "wl-paste --type text --watch cliphist store",
        "wl-paste --type image --watch cliphist store",
        "blueman-applet",
    }) do hl.exec_cmd(cmd) end
end)

-----------------------
---- LOOK AND FEEL ----
-----------------------
-- Theme colours
local found, look = pcall(dofile, HOME .. "/.config/sakura/hypr-colors.lua")
if not found then look = { accent = "rgba(6a6983ff)", line = "rgba(33333bff)", ground = "rgba(151517ff)", text = "rgba(d6d7e2ff)" } end
local accent, line, ground, text = look.accent, look.line, look.ground, look.text

-- True only when the NVIDIA card is switched on (Hybrid mode)
local nvidia = (function()
    local f = io.open("/dev/nvidia0")
    if f then f:close() end
    return f ~= nil
end)()

hl.config({
    general = {
        border_size = 2,
        gaps_in = 2,
        gaps_out = 4,
        col = { active_border = accent, inactive_border = line },
        resize_on_border = true,
        layout = "dwindle",
        snap = { enabled = true },
    },
    decoration = {
        rounding = 10,
        active_opacity = 1.0,
        inactive_opacity = 1.0,
        fullscreen_opacity = 1.0,
        dim_inactive = false,
        dim_special = 0.4,
        shadow = { enabled = false },
        blur = {
            enabled = true, size = 10, passes = 2, new_optimizations = true,
            xray = false, ignore_opacity = true, special = false, popups = false,
            vibrancy = 0.2, noise = 0.015, contrast = 1.0, brightness = 0.9,
        },
    },
    group = {
        col = { border_active = accent, border_inactive = line },
        groupbar = {
            font_family = "FantasqueSansM Nerd Font", font_size = 12, height = 20,
            text_color = text, gradients = true, rounding = 0, gradient_rounding = 0, indicator_height = 0,
            col = { active = line, inactive = ground },
        },
    },
    dwindle = { preserve_split = true },
    master  = { new_status = "master", new_on_top = true, mfact = 0.5 },
    input = {
        kb_layout = "us", kb_variant = "", kb_model = "", kb_options = "", kb_rules = "",
        repeat_rate = 50,
        repeat_delay = 300,
        sensitivity = 0,
        numlock_by_default = true,
        left_handed = false,
        follow_mouse = 1,
        float_switch_override_focus = 0,
        touchpad = {
            disable_while_typing = true,
            natural_scroll = true,
            clickfinger_behavior = false,
            middle_button_emulation = false,
            tap_to_click = true,
            drag_lock = 0,
        },
        touchdevice = { enabled = true },
        tablet = { transform = 0, left_handed = false },
    },
    gestures = {
        workspace_swipe_distance = 500,
        workspace_swipe_invert = true,
        workspace_swipe_min_speed_to_force = 30,
        workspace_swipe_cancel_ratio = 0.5,
        workspace_swipe_create_new = true,
        workspace_swipe_forever = true,
    },
    misc = {
        disable_hyprland_logo = true,
        disable_splash_rendering = true,
        vrr = 2,
        mouse_move_enables_dpms = true,
        enable_swallow = false,
        swallow_regex = "^(kitty)$",
        focus_on_activate = false,
        initial_workspace_tracking = 0,
        middle_click_paste = false,
        enable_anr_dialog = true,
        anr_missed_pings = 15,
        allow_session_lock_restore = true,
        on_focus_under_fullscreen = 2,   -- a new window un-maximises the current one and tiles next to it (1 = covers the screen instead)
    },
    debug    = { vfr = true },
    binds    = { workspace_back_and_forth = true, allow_workspace_cycles = true, pass_mouse_when_bound = false },
    xwayland = { enabled = true, force_zero_scaling = true },
    render   = { direct_scanout = 0 },
    cursor = {
        sync_gsettings_theme = true,
        no_hardware_cursors = nvidia and 1 or 0,   -- drawing the pointer in software repaints the screen on every mouse move
        enable_hyprcursor = true,
        warp_on_change_workspace = 2,
        no_warps = true,
    },
})

-- Animations: still read from UserConfigs/UserAnimations.conf, so the
-- animations menu (SUPER+SHIFT+A), which overwrites that file, keeps working.
local function split(s)
    local out = {}
    for part in (s .. ","):gmatch("([^,]*),") do out[#out + 1] = part:match("^%s*(.-)%s*$") end
    return out
end
for _, l in ipairs(lines_of(hypr .. "/UserConfigs/UserAnimations.conf")) do
    local key, val = l:gsub("#.*", ""):match("^%s*(%w+)%s*=%s*(.-)%s*$")
    if key == "enabled" then
        hl.config({ animations = { enabled = val == "yes" or val == "true" or val == "1" or val == "on" } })
    elseif key == "bezier" then
        local p = split(val)
        hl.curve(p[1], { type = "bezier", points = {
            { tonumber(p[2]), tonumber(p[3]) }, { tonumber(p[4]), tonumber(p[5]) } } })
    elseif key == "animation" then
        local p = split(val)
        local on = p[2] == "1" or p[2] == "yes" or p[2] == "true" or p[2] == "on"
        if on then
            hl.animation({ leaf = p[1], enabled = true, speed = math.min(tonumber(p[3]) or 1, 100), -- 100 is the maximum
                bezier = (p[4] and p[4] ~= "") and p[4] or "default",
                style = (p[5] and p[5] ~= "") and p[5] or nil })
        else
            hl.animation({ leaf = p[1], enabled = false })
        end
    end
end

---------------------
---- KEYBINDINGS ----
---------------------
local dsp = hl.dsp
local M = "SUPER + "

local function bind(keys, desc, action, opts)
    opts = opts or {}
    opts.description = desc
    if type(action) == "string" then action = dsp.exec_cmd(action) end
    hl.bind(keys, action, opts)
end
local function s(name) return scripts .. "/" .. name end
local function u(name) return userScripts .. "/" .. name end

local function zoom(mult)
    return function()
        local f = math.max(tonumber(hl.get_config("cursor.zoom_factor")) or 1, 1)
        hl.config({ cursor = { zoom_factor = math.max(f * mult, 1) } })
    end
end

-- Apps and menus
bind(M .. "D", "app launcher", "pkill rofi || true && rofi -show combi")
bind(M .. "B", "open default browser", 'xdg-open "https://"')
bind(M .. "A", "desktop overview", s("OverviewToggle.sh"))
bind(M .. "Return", "open terminal", term)
bind(M .. "E", "file manager", files)
bind(M .. "H", "search keybinds", s("KeyBinds.sh"))
bind(M .. "ALT + R", "refresh bar and menus", s("Refresh.sh"))
bind(M .. "ALT + E", "emoji menu", s("RofiEmoji.sh"))
bind(M .. "S", "web search", s("RofiSearch.sh"))
bind(M .. "CTRL + S", "window switcher", "rofi -show window")
bind(M .. "ALT + O", "toggle blur", s("ChangeBlur.sh"))
bind(M .. "SHIFT + G", "toggle game mode", s("GameMode.sh"))
bind(M .. "ALT + L", "toggle master/dwindle layout", s("ChangeLayout.sh"))
bind(M .. "ALT + V", "clipboard manager", s("ClipManager.sh"))
bind(M .. "SHIFT + Return", "dropdown terminal", s("Dropterminal.sh") .. " " .. term)
bind(M .. "CTRL + ALT + B", "toggle waybar", "pkill -SIGUSR1 waybar")
bind(M .. "CTRL + B", "waybar styles menu", s("WaybarStyles.sh"))
bind(M .. "ALT + B", "waybar layout menu", s("WaybarLayout.sh"))
bind(M .. "N", "toggle night light", s("Hyprsunset.sh") .. " toggle; pkill -RTMIN+10 -x waybar")
bind(M .. "W", "select wallpaper", u("WallpaperSelect.sh"))
bind("CTRL + ALT + W", "random wallpaper", u("WallpaperRandom.sh"))
bind(M .. "ALT + W", "pause / resume live wallpaper", u("LiveWallpaper.sh") .. " toggle")
bind(M .. "SHIFT + K", "search keybinds", s("KeyBinds.sh"))
bind(M .. "SHIFT + A", "animations menu", s("Animations.sh"))
bind(M .. "ALT + C", "calculator", u("RofiCalc.sh"))
bind(M .. "SHIFT + N", "notification panel", "swaync-client -t -sw")
bind("ALT + Shift_L", "switch keyboard layout globally", s("KeyboardLayout.sh") .. " switch", { locked = true, non_consuming = true })

-- Session
bind("CTRL + ALT + Delete", "exit Hyprland", dsp.exit())
bind("CTRL + ALT + L", "lock screen", s("LockScreen.sh"))
bind("CTRL + ALT + P", "power menu", s("Wlogout.sh"))
bind("XF86PowerOff", "power menu", s("Wlogout.sh"))

-- Windows
bind(M .. "Q", "close active window", dsp.window.close())
bind(M .. "SHIFT + Q", "terminate active process", s("KillActiveProcess.sh"))
bind(M .. "SHIFT + F", "fullscreen", dsp.window.fullscreen({ mode = "fullscreen" }))
bind(M .. "CTRL + F", "maximize window", dsp.window.fullscreen({ mode = "maximized" }))
bind(M .. "Space", "float current window", dsp.window.float({ action = "toggle" }))
bind(M .. "ALT + Space", "float all windows", function()
    local ws = hl.get_active_workspace()
    if not ws then return end
    local wins, action = hl.get_workspace_windows(ws), "off"
    for _, w in ipairs(wins) do if not w.floating then action = "on" end end
    for _, w in ipairs(wins) do hl.dispatch(dsp.window.float({ window = w, action = action })) end
end)
bind(M .. "CTRL + O", "toggle active window opacity", dsp.window.set_prop({ prop = "opaque", value = "toggle" }))
bind(M .. "ALT + mouse_down", "zoom in", zoom(2.0))
bind(M .. "ALT + mouse_up", "zoom out", zoom(0.5))

-- Layout. J/K/O were previously added at login by helper scripts.
bind(M .. "CTRL + D", "remove master", dsp.layout("removemaster"))
bind(M .. "I", "add master", dsp.layout("addmaster"))
bind(M .. "CTRL + Return", "swap with master", dsp.layout("swapwithmaster"))
bind(M .. "SHIFT + I", "toggle split (dwindle)", dsp.layout("togglesplit"))
bind(M .. "O", "toggle split (dwindle)", dsp.layout("togglesplit"))
bind(M .. "P", "toggle pseudo (dwindle)", dsp.window.pseudo())
bind(M .. "M", "set split ratio 0.3", dsp.layout("splitratio 0.3"))
bind(M .. "J", "cycle next window", dsp.window.cycle_next())
bind(M .. "K", "cycle previous window", dsp.window.cycle_next({ next = false }))
bind("ALT + Tab", "cycle next window", function()
    hl.dispatch(dsp.window.cycle_next())
    hl.dispatch(dsp.window.alter_zorder({ mode = "top" }))
end)

local dirs = { left = { "left", -50, 0 }, right = { "right", 50, 0 }, up = { "up", 0, -50 }, down = { "down", 0, 50 } }
for key, d in pairs(dirs) do
    bind(M .. key, "focus " .. key, dsp.focus({ direction = d[1] }))
    bind(M .. "SHIFT + " .. key, "resize " .. key, dsp.window.resize({ x = d[2], y = d[3], relative = true }), { repeating = true })
    bind(M .. "CTRL + " .. key, "move window " .. key, dsp.window.move({ direction = d[1] }))
    bind(M .. "ALT + " .. key, "swap window " .. key, dsp.window.swap({ direction = d[1] }))
end
bind(M .. "mouse:272", "move window", dsp.window.drag(), { mouse = true })
bind(M .. "mouse:273", "resize window", dsp.window.resize(), { mouse = true })

-- Groups. SUPER+Tab always did both: next in group and next workspace.
bind(M .. "G", "toggle group", dsp.group.toggle())
bind(M .. "CTRL + Tab", "change active in group", dsp.group.next())
bind(M .. "Tab", "next in group / next workspace", function()
    hl.dispatch(dsp.group.next())
    hl.dispatch(dsp.focus({ workspace = "m+1" }))
end)
bind(M .. "SHIFT + Tab", "previous in group / previous workspace", function()
    hl.dispatch(dsp.group.prev())
    hl.dispatch(dsp.focus({ workspace = "m-1" }))
end)
bind(M .. "CTRL + K", "move left into group", dsp.window.move({ into_group = "left" }))
bind(M .. "CTRL + L", "move right into group", dsp.window.move({ into_group = "right" }))
bind(M .. "CTRL + H", "move active out of group", dsp.window.move({ out_of_group = true }))

-- Workspaces (code:10-19 = number row 1-0)
for i = 1, 10 do
    local key = "code:" .. (i + 9)
    bind(M .. key, "workspace " .. i, dsp.focus({ workspace = i }))
    bind(M .. "SHIFT + " .. key, "move to workspace " .. i, dsp.window.move({ workspace = i }))
    bind(M .. "CTRL + " .. key, "move silently to workspace " .. i, dsp.window.move({ workspace = i, follow = false }))
end
bind(M .. "SHIFT + bracketleft", "move to previous workspace", dsp.window.move({ workspace = "-1" }))
bind(M .. "SHIFT + bracketright", "move to next workspace", dsp.window.move({ workspace = "+1" }))
bind(M .. "CTRL + bracketleft", "move silently to previous workspace", dsp.window.move({ workspace = "-1", follow = false }))
bind(M .. "CTRL + bracketright", "move silently to next workspace", dsp.window.move({ workspace = "+1", follow = false }))
bind(M .. "mouse_down", "next workspace", dsp.focus({ workspace = "e+1" }))
bind(M .. "mouse_up", "previous workspace", dsp.focus({ workspace = "e-1" }))
bind(M .. "period", "next workspace", dsp.focus({ workspace = "e+1" }))
bind(M .. "comma", "previous workspace", dsp.focus({ workspace = "e-1" }))
bind(M .. "SHIFT + U", "move to special workspace", dsp.window.move({ workspace = "special" }))
bind(M .. "U", "toggle special workspace", dsp.workspace.toggle_special())
for key, dir in pairs({ F9 = "l", F10 = "r", F11 = "u", F12 = "d" }) do
    bind(M .. "CTRL + " .. key, "move workspace to monitor " .. dir, dsp.workspace.move({ monitor = dir }))
end

-- Media and laptop keys
local L, LE, E = { locked = true }, { locked = true, repeating = true }, { repeating = true }
for _, b in ipairs({
    { "XF86AudioRaiseVolume", "volume up", s("Volume.sh") .. " --inc", LE },
    { "XF86AudioLowerVolume", "volume down", s("Volume.sh") .. " --dec", LE },
    { "ALT + XF86AudioRaiseVolume", "volume up precise", s("Volume.sh") .. " --inc-precise", LE },
    { "ALT + XF86AudioLowerVolume", "volume down precise", s("Volume.sh") .. " --dec-precise", LE },
    { "XF86AudioMicMute", "toggle mic mute", s("Volume.sh") .. " --toggle-mic", L },
    { "XF86AudioMute", "toggle mute", s("Volume.sh") .. " --toggle", L },
    { "XF86Sleep", "sleep", "systemctl suspend", L },
    { "XF86RFKill", "airplane mode", s("AirplaneMode.sh"), L },
    { "XF86AudioPause", "pause", s("MediaCtrl.sh") .. " --pause", L },
    { "XF86AudioPlay", "play", s("MediaCtrl.sh") .. " --pause", L },
    { "XF86AudioNext", "next track", s("MediaCtrl.sh") .. " --nxt", L },
    { "XF86AudioPrev", "previous track", s("MediaCtrl.sh") .. " --prv", L },
    { "XF86AudioStop", "stop", s("MediaCtrl.sh") .. " --stop", L },
    { "XF86KbdBrightnessDown", "keyboard brightness down", s("BrightnessKbd.sh") .. " --dec", E },
    { "XF86KbdBrightnessUp", "keyboard brightness up", s("BrightnessKbd.sh") .. " --inc", E },
    { "XF86MonBrightnessDown", "brightness down", s("Brightness.sh") .. " --dec", E },
    { "XF86MonBrightnessUp", "brightness up", s("Brightness.sh") .. " --inc", E },
    { "XF86TouchpadToggle", "toggle touchpad", s("TouchPad.sh") },
}) do
    local o = {}
    for k, v in pairs(b[4] or {}) do o[k] = v end
    bind(b[1], b[2], b[3], o)
end

-- Screenshots
local shot = s("ScreenShot.sh")
for _, key in ipairs({ "Print", "F6" }) do
    bind(M .. key, "screenshot now", shot .. " --now")
    bind(M .. "SHIFT + " .. key, "screenshot (area)", shot .. " --area")
    bind(M .. "CTRL + " .. key, "screenshot in 5s", shot .. " --in5")
    bind("ALT + " .. key, "screenshot active window", shot .. " --active")
end
bind(M .. "CTRL + SHIFT + Print", "screenshot in 10s", shot .. " --in10")
bind(M .. "ALT + F6", "screenshot in 10s", shot .. " --in10")
bind(M .. "SHIFT + S", "screenshot (swappy)", shot .. " --swappy")

------------------
---- GESTURES ----
------------------
hl.gesture({ fingers = 3, direction = "horizontal", action = "workspace" })
hl.gesture({ fingers = 3, direction = "up", action = function() hl.exec_cmd(s("OverviewToggle.sh")) end })
hl.gesture({ fingers = 4, direction = "up", action = zoom(1.5) })
hl.gesture({ fingers = 4, direction = "down", action = zoom(1 / 1.5) })

----------------------
---- WINDOW RULES ----
----------------------
local function rule(match, effects)
    effects.match = match
    hl.window_rule(effects)
end
local function pct(w, h) return { "monitor_w*" .. w, "monitor_h*" .. h } end

-- Tags by window class
for _, t in ipairs({
    { "browser", "^([Ff]irefox|org.mozilla.firefox|[Ff]irefox-esr|[Ff]irefox-bin)$" },
    { "browser", "^([Gg]oogle-chrome(-beta|-dev|-unstable)?)$" },
    { "browser", "^(chrome-.+-Default)$" },
    { "browser", "^([Cc]hromium)$" },
    { "browser", "^([Mm]icrosoft-edge(-stable|-beta|-dev|-unstable))$" },
    { "browser", "^(Brave-browser(-beta|-dev|-unstable)?)$" },
    { "browser", "^([Tt]horium-browser|[Cc]achy-browser)$" },
    { "browser", "^(zen-alpha|zen)$" },
    { "notif", "^(swaync-control-center|swaync-notification-window|swaync-client|class)$" },
    { "KooL-Settings", "^(nwg-displays|nwg-look)$" },
    { "terminal", "^(Alacritty|kitty|kitty-dropterm)$" },
    { "email", "^([Tt]hunderbird|org.mozilla.Thunderbird)$" },
    { "email", "^(eu.betterbird.Betterbird)$" },
    { "email", "^(org.gnome.Evolution)$" },
    { "projects", "^(codium|codium-url-handler|VSCodium)$" },
    { "projects", "^(VSCode|code|code-url-handler)$" },
    { "projects", "^(jetbrains-.+)$" },
    { "projects", "^(dev.zed.Zed|antigravity)$" },
    { "screenshare", "^(com.obsproject.Studio)$" },
    { "im", "^([Dd]iscord|[Ww]ebCord|[Vv]esktop)$" },
    { "im", "^([Ff]erdium)$" },
    { "im", "^([Ww]hatsapp-for-linux)$" },
    { "im", "^(org.telegram.desktop|io.github.tdesktop_x64.TDesktop)$" },
    { "im", "^(teams-for-linux)$" },
    { "im", "^(im.riot.Riot|Element)$" },
    { "games", "^(gamescope)$" },
    { "games", "^(steam_app_[0-9]+)$" },
    { "gamestore", "^([Ss]team)$" },
    { "gamestore", "^(com.heroicgameslauncher.hgl)$" },
    { "file-manager", "^([Tt]hunar|org.gnome.Nautilus|[Pp]cmanfm-qt)$" },
    { "file-manager", "^(app.drey.Warp)$" },
    { "wallpaper", "^([Ww]aytrogen)$" },
    { "multimedia", "^([Aa]udacious)$" },
    { "multimedia_video", "^([Mm]pv|vlc)$" },
    { "settings", "^(wihotspot(-gui)?)$" },
    { "settings", "^([Bb]aobab|org.gnome.[Bb]aobab)$" },
    { "settings", "^(gnome-disks|wihotspot(-gui)?)$" },
    { "settings", "^(file-roller|org.gnome.FileRoller)$" },
    { "settings", "^(nm-applet|nm-connection-editor|blueman-manager)$" },
    { "settings", "^(pavucontrol|org.pulseaudio.pavucontrol|com.saivert.pwvucontrol)$" },
    { "settings", "^(qt5ct|qt6ct)$" },
    { "settings", "(xdg-desktop-portal-gtk)" },
    { "settings", "^(org.kde.polkit-kde-authentication-agent-1)$" },
    { "settings", "^([Rr]ofi)$" },
    { "settings", "^(btrfs-assistant)$" },
    { "settings", "^(timeshift-gtk)$" },
    { "viewer", "^(gnome-system-monitor|org.gnome.SystemMonitor|io.missioncenter.MissionCenter)$" },
    { "viewer", "^(evince)$" },
    { "viewer", "^(eog|org.gnome.Loupe)$" },
}) do rule({ class = t[2] }, { tag = "+" .. t[1] }) end

-- Tags by window title
for _, t in ipairs({
    { "KooL_Cheat", "^(KooL Quick Cheat Sheet)$" },
    { "KooL_Settings", "^(KooL Hyprland Settings)$" },
    { "gamestore", "^([Ll]utris)$" },
    { "settings", "^(ROG Control)$" },
    { "settings", "(Kvantum Manager)" },
}) do rule({ title = t[2] }, { tag = "+" .. t[1] }) end

rule({ tag = "multimedia_video" }, { no_blur = true, opacity = "1.0" })
rule({ tag = "multimedia" }, { no_blur = true, opacity = "1.0" })

-- kitty saves "maximised" when it closes and asks for it again on every start, which
-- covers the other windows. Ignore that request, so terminals and btop tile. SUPER+CTRL+F still maximises.
rule({ class = "^(kitty)$" }, { suppress_event = "maximize" })

-- Position and floating
rule({ tag = "KooL_Cheat" }, { float = true, center = true, size = pct(0.65, 0.9) })
rule({ tag = "KooL-Settings" }, { float = true, center = true })
rule({ tag = "wallpaper" }, { float = true, center = true, size = pct(0.7, 0.7) })
rule({ tag = "settings" }, { float = true, center = true, size = pct(0.7, 0.7) })
rule({ tag = "viewer" }, { float = true, center = true })
rule({ title = "^(ROG Control)$" }, { center = true })
rule({ title = "^(Keybindings)$" }, { center = true })
rule({ class = "^(pavucontrol|org.pulseaudio.pavucontrol|com.saivert.pwvucontrol)$" }, { center = true })
rule({ class = "([Zz]oom|onedriver|onedriver-launcher)" }, { float = true })
rule({ class = "(org.gnome.Calculator|qalculate-gtk)" }, { float = true })
rule({ class = "^(mpv|com.github.rafostar.Clapper)$" }, { float = true })
rule({ class = "^([Qq]alculate-gtk)$" }, { float = true })
rule({ class = "^([Ff]erdium)$" }, { float = true, center = true, size = pct(0.6, 0.7) })
rule({ title = "^(Authentication Required)$" }, { float = true, center = true })
rule({ class = "(codium|codium-url-handler|VSCodium)", title = "negative:(.*codium.*|.*VSCodium.*)" }, { float = true })
rule({ class = "^(com.heroicgameslauncher.hgl)$", title = "negative:(Heroic Games Launcher)" }, { float = true })
rule({ class = "^([Ss]team)$", title = "negative:^([Ss]team)$" }, { float = true })
rule({ title = "^(Add Folder to Workspace)$" }, { float = true, center = true, size = pct(0.7, 0.6) })
rule({ title = "^(Save As)$" }, { float = true, center = true, size = pct(0.7, 0.6) })
rule({ initial_title = "(Open Files)" }, { float = true, size = pct(0.7, 0.6) })
rule({ title = "^(SDDM Background)$" }, { float = true, center = true, size = pct(0.16, 0.12) })
rule({ class = "^(yad)$" }, { float = true, center = true, size = pct(0.2, 0.2) })
rule({ class = "^(hyprland-donate-screen)$" }, { float = true, center = true })

rule({ fullscreen = true }, { idle_inhibit = "fullscreen" })

rule({ class = "^(deluge)$" }, { opacity = "0.9 0.8" })
rule({ class = "^(seahorse)$" }, { opacity = "0.9 0.8" })

rule({ tag = "games" }, { no_blur = true, fullscreen = false })
rule({ class = "^(jetbrains-*)" }, { no_initial_focus = true })
rule({ title = "^(wind.*)$" }, { no_initial_focus = true })

rule({ class = "^([Ww]hatsapp-for-linux|ZapZap|com.rtosta.zapzap)$" },
    { name = "Whatsapp-zapzap", center = true, size = pct(0.6, 0.7) })
rule({ title = "^(Picture-in-Picture)$" }, {
    name = "Picture-in-Picture", float = true, pin = true, keep_aspect_ratio = true,
    opacity = "0.95 0.75", size = pct(0.3, 0.3), move = pct(0.72, 0.07),
})
rule({ class = "^(thunar)$", title = "^(File Operation Progress)$" },
    { name = "Thunar-Progress-bar", float = true, center = true, size = pct(0.26, 0.18) })

hl.workspace_rule({ workspace = "s[true]", gaps_out = 100 })   -- the special workspace floats above the rest
hl.layer_rule({ match = { namespace = "rofi" }, blur = true, ignore_alpha = 0.2 })
hl.layer_rule({ match = { namespace = "^(swaync-.*)$" }, blur = true, ignore_alpha = 0.2 })
hl.layer_rule({ match = { namespace = "waybar" }, blur = true, ignore_alpha = 0.2, xray = true })   -- xray: reuse the cached wallpaper blur
hl.layer_rule({ match = { namespace = "powermenu" }, blur = true, ignore_alpha = 0.1, animation = "fade", xray = true })   -- xray: much cheaper while it is open

-- Yours: monitors, keyboard layout, extra keybinds.
local mine = io.open(hypr .. "/local.lua")
if mine then mine:close(); dofile(hypr .. "/local.lua") end
