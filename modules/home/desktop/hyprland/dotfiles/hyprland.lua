-- Hyprland Configuration (Lua)
-- See https://wiki.hypr.land/Configuring/Start/

-- Load Nix-generated theme colors
-- Theme file is written by hyprland.nix as a sibling to hypr/:
--   ~/.config/hypr-theme.lua
local config_home = os.getenv("XDG_CONFIG_HOME") or (os.getenv("HOME") .. "/.config")
local theme = dofile(config_home .. "/hypr-theme.lua")

-- Feature toggles
local enable_transparency = true

------------------------------------------------------------
-- Monitors
------------------------------------------------------------

-- Top 144 Hz (10-bit)
-- P275MV MAX: 1600 nit peak brightness
local top_monitor = "DP-3"
hl.monitor({
    output = top_monitor,
    mode = "3840x2160@144",
    position = "2160x0",
    scale = 1,
    bitdepth = 10,
})

-- Middle 170 Hz (10-bit)
-- P275MV MAX: 1600 nit peak brightness
local primary_monitor = "DP-4"
hl.monitor({
    output = primary_monitor,
    mode = "3840x2160@170",
    position = "2160x2160",
    scale = 1,
    bitdepth = 10,
})

-- Bottom 60 Hz LG (10-bit, rotated)
local bottom_monitor = "DP-2"
hl.monitor({
    output = bottom_monitor,
    mode = "3840x2160@60",
    position = "0x1320",
    scale = 1,
    bitdepth = 10,
    transform = 1,
})

-- Per-monitor workspace blocks (10 workspaces per screen, keyed by name so DRM order can't shift them)
local monitor_order = { primary_monitor, top_monitor, bottom_monitor }
local monitor_offsets = {
    [primary_monitor] = 0,  -- DP-3: 1..10
    [top_monitor]     = 10, -- DP-2: 11..20
    [bottom_monitor]  = 20, -- DP-1: 21..30
}

for _, mon in ipairs(monitor_order) do
    local offset = monitor_offsets[mon]
    for slot = 1, 10 do
        hl.workspace_rule({
            workspace = tostring(offset + slot),
            monitor = mon,
            default = (slot == 1),
        })
    end
end

hl.workspace_rule({
    workspace = "11", -- slot 1 on DP-2
    monitor = top_monitor,
    gaps_out = { top = 20, right = 1930, bottom = 20, left = 20 }, -- reserves right half of 3840px DP-2 for floating slots
})

------------------------------------------------------------
-- Input
------------------------------------------------------------

hl.config({
    input = {
        kb_layout = "us,ru",
        kb_options = "grp:alt_space_toggle,caps:hyper",

        follow_mouse = 0,
        touchpad = {
            natural_scroll = false,
        },

        sensitivity = 0, -- -1.0 to 1.0, 0 means no modification
    },
})

------------------------------------------------------------
-- Cursor
------------------------------------------------------------

hl.config({
    cursor = {
        no_hardware_cursors = true,
        default_monitor = primary_monitor,
    },
})

------------------------------------------------------------
-- Environment variables
------------------------------------------------------------

hl.env("XCURSOR_THEME", "WhiteSur-cursors")
hl.env("XCURSOR_SIZE", "24")
-- NVIDIA env vars — uncomment if re-enabling the NVIDIA GPU
-- hl.env("GBM_BACKEND", "nvidia-drm")
-- hl.env("__GLX_VENDOR_LIBRARY_NAME", "nvidia")
hl.env("ENABLE_HDR_WSI", "1")

------------------------------------------------------------
-- General
------------------------------------------------------------

-- Register native Lua BSP binary-tree layout before setting general.layout = "lua:bsp"
local bsp_layout = dofile(config_home .. "/hypr/bsp_layout.lua")
bsp_layout.register()

hl.config({
    general = {
        gaps_in = 10,
        gaps_out = 20,
        border_size = 2,
        ["col.active_border"]   = theme.border_active,
        ["col.inactive_border"] = theme.border_inactive,

        layout = "lua:bsp",

        allow_tearing = false,
    },
})

------------------------------------------------------------
-- Decoration
------------------------------------------------------------

hl.config({
    decoration = {
        rounding = 8,

        blur = {
            enabled = enable_transparency,
            variant = 0, -- kawase by default; toggled to acrylic (8) while Rofi is open
            size = 10,
            passes = 1,

            vibrancy = 0.1696,

            acrylic = {
                refraction = 22,
                bulb = 48,
                clarity = 0.0, -- 0 = pure creamy blurred backdrop (no sharpTex bleed-through); keeps curved bevel refraction + Fresnel/specular rim
                aberration = 0.03,
                tint = "rgba(cad3f516)",
            },
        },

        shadow = {
            enabled = true,
            range = 25,
            render_power = 3,
            offset = { 0, 8 },
            color = "rgba(000000AA)",
            color_inactive = "rgba(00000077)",
        },
    },
})

------------------------------------------------------------
-- Animations
------------------------------------------------------------

hl.config({
    animations = {
        enabled = true,

        bezier = { "myBezier", 0.05, 0.9, 0.1, 1.05 },

        animation = {
            { "windows", 1, 7, "myBezier" },
            { "windowsOut", 1, 7, "default", "popin 80%" },
            { "border", 1, 10, "default" },
            { "borderangle", 1, 8, "default" },
            { "fade", 1, 7, "default" },
            { "workspaces", 1, 6, "default" },
        },
    },
})

------------------------------------------------------------
-- Layout
------------------------------------------------------------

hl.config({
    dwindle = {
        preserve_split = true,
    },
})

------------------------------------------------------------
-- Misc
------------------------------------------------------------

hl.config({
    misc = {
        force_default_wallpaper = 1,
        disable_hyprland_logo = false,
    },
})

------------------------------------------------------------
-- Window rules
------------------------------------------------------------

-- Float Bitwarden popup from Vivaldi (not all Vivaldi windows)
hl.window_rule({
    match = {
        class = "^(vivaldi-stable)$",
        title = "^(Bitwarden.*)$",
    },
    float = true,
})

-- Right-half floating slots on workspace 11 (DP-2, 3840x2160, bottom Waybar reserves 56px)
-- Matches 2x2 tiled grid: gaps_in=10 (20px inner), gaps_out=20, border_size=2
local slots_dp2 = {
    top_right    = { size = "1886 1018", move = "1932 22" },   -- B
    bottom_right = { size = "1886 1018", move = "1932 1064" }, -- D
}

-- Pin Americas to bottom-right slot (D) on workspace 11 (DP-2)
hl.window_rule({
    match = {
        class = "^(victory.exe)$",
        title = "^(Americas.*)$",
    },
    workspace = "11 silent",
    float = true,
    size = slots_dp2.bottom_right.size,
    move = slots_dp2.bottom_right.move,
})

-- Pin Tracy Profiler to top-right slot (B) on workspace 11 (DP-2)
hl.window_rule({
    match = {
        class = "^(tracy)$",
    },
    workspace = "11 silent",
    float = true,
    size = slots_dp2.top_right.size,
    move = slots_dp2.top_right.move,
})

-- Float NVIDIA Nsight Systems on workspace 21 (DP-1, third monitor)
hl.window_rule({
    match = {
        class = "^(nsys-ui.*)$",
    },
    workspace = "21 silent",
    float = true,
})

------------------------------------------------------------
-- Layer rules
------------------------------------------------------------

if enable_transparency then
    -- Frosted-glass blur behind SwayNC control center and notification popups
    hl.layer_rule({
        name = "swaync-control-center-blur",
        match = { namespace = "^swaync-control-center$" },
        blur = true,
        ignore_alpha = 0.2,
    })

    hl.layer_rule({
        name = "swaync-notification-blur",
        match = { namespace = "^swaync-notification-window$" },
        blur = true,
        ignore_alpha = 0.2,
    })

    -- Liquid-glass (acrylic) blur behind Rofi launcher
    hl.layer_rule({
        name = "rofi-blur",
        match = { namespace = "^rofi$" },
        blur = true,
        ignore_alpha = 0.1,
    })
end

-- Disable compositor pop-in animation on drag-landing hint (animates internally)
hl.layer_rule({
    name = "hypr-drag-hint-noanim",
    match = { namespace = "^hypr-drag-hint$" },
    no_anim = true,
})

if enable_transparency then
    -- Scope native acrylic blur to Rofi's lifetime so other layers/windows keep lightweight kawase
    local function set_rofi_acrylic(active)
        if active then
            hl.config({
                decoration = {
                    blur = {
                        variant = 0, -- acrylic
                        size = 4,
                        passes = 4,
                        vibrancy = 0.45,
                        vibrancy_darkness = 0.2,
                        contrast = 0.95,
                        brightness = 0.62,
                        noise = 0.018,
                    },
                },
            })
        else
            hl.config({
                decoration = {
                    blur = {
                        variant = 0, -- kawase
                        size = 4,
                        passes = 4,
                        vibrancy = 0.1696,
                        vibrancy_darkness = 0.0,
                        contrast = 0.8916,
                        brightness = 1.0,
                        noise = 0.0117,
                    },
                },
            })
        end
    end

    hl.on("layer.opened", function(layer)
        if layer and layer.namespace == "rofi" then
            set_rofi_acrylic(true)
        end
    end)

    hl.on("layer.closed", function(layer)
        if layer and layer.namespace == "rofi" then
            set_rofi_acrylic(false)
        end
    end)
end

------------------------------------------------------------
-- Key bindings
------------------------------------------------------------

local mainMod = "SUPER"

-- Application shortcuts
hl.bind(mainMod .. " + Q", hl.dsp.exec_cmd("ghostty"))
hl.bind(mainMod .. " + SHIFT + C", hl.dsp.window.close())
hl.bind(mainMod .. " + M", hl.dsp.exit())
hl.bind(mainMod .. " + E", hl.dsp.exec_cmd("nautilus"))
hl.bind(mainMod .. " + V", hl.dsp.window.float({ action = "toggle" }))
hl.bind(mainMod .. " + P", hl.dsp.exec_cmd("rofi -show drun"))
hl.bind(mainMod .. " + F", hl.dsp.window.fullscreen({ mode = "maximized" }))
hl.bind(mainMod .. " + SHIFT + F", hl.dsp.window.fullscreen({ mode = "fullscreen" }))

-- Notifications (SwayNC)
hl.bind(mainMod .. " + N", hl.dsp.exec_cmd("swaync-client -t -sw"))
hl.bind(mainMod .. " + SHIFT + N", hl.dsp.exec_cmd("swaync-client -d -sw"))

-- Move focus with mainMod + arrow keys
hl.bind(mainMod .. " + left",  hl.dsp.focus({ direction = "l" }))
hl.bind(mainMod .. " + right", hl.dsp.focus({ direction = "r" }))
hl.bind(mainMod .. " + up",    hl.dsp.focus({ direction = "u" }))
hl.bind(mainMod .. " + down",  hl.dsp.focus({ direction = "d" }))

-- AwesomeWM-style window navigation & layout manipulation (Super + hjkl / Super + Shift + hjkl)
hl.bind(mainMod .. " + j", hl.dsp.window.cycle_next())
hl.bind(mainMod .. " + k", hl.dsp.window.cycle_next({ prev = true }))
hl.bind(mainMod .. " + l", hl.dsp.layout("splitratio +0.05"), { repeating = true })
hl.bind(mainMod .. " + h", hl.dsp.layout("splitratio -0.05"), { repeating = true })

hl.bind(mainMod .. " + SHIFT + j", hl.dsp.layout("swapdir d"))
hl.bind(mainMod .. " + SHIFT + k", hl.dsp.layout("swapdir u"))
hl.bind(mainMod .. " + SHIFT + h", hl.dsp.layout("swapdir l"))
hl.bind(mainMod .. " + SHIFT + l", hl.dsp.layout("swapdir r"))

-- Hold-to-glow Waybar plasma indicator on keyboard monitor switches:
--   - Pressing Caps+Tab / Caps+1..3 sets state="active" (fast 0.2s fade-in, stays lit while Caps is held)
--   - Releasing Caps (code:66) sets state="decay" (immediate smooth 1.0s fade-out)
--   - Never triggered by mouse movement or clicks.
local glow_monitor = nil

local function set_monitor_glow(state, mon_name)
    hl.exec_cmd(
        "sh -c 'printf \"%s %s\\n\" \""
            .. state
            .. "\" \""
            .. (mon_name or "")
            .. "\" > \"${XDG_RUNTIME_DIR:-/tmp}/waybar-focus-glow\"; pkill -RTMIN+10 waybar'"
    )
end

local function activate_monitor_glow(mon_name)
    glow_monitor = mon_name
    set_monitor_glow("active", mon_name)
end

-- Listen to raw keyboard release events for physical Caps Lock (evdev 58 / XKB 66).
-- Unlike `bindr`, `input.keyboard.key` always fires on Caps release even when other
-- keys (1, 2, 3, Tab, Shift) were pressed while Caps was held.
hl.on("input.keyboard.key", function(a, b, c)
    if not glow_monitor then
        return
    end
    local key, state
    if type(a) == "table" then
        key = a.keycode or a.key or a[1]
        state = a.state
        if state == nil then
            state = a.pressed
        end
    else
        key = a
        state = (c ~= nil) and c or b
    end
    local released = (state == 0 or state == false or state == "released")
    if released and (key == 58 or key == 66) then
        local mon = glow_monitor
        glow_monitor = nil
        set_monitor_glow("decay", mon)
    end
end)

-- Switch focus between screens (Caps = MOD3 via caps:hyper):
--   Caps+Tab / Caps+Shift+Tab cycle monitors forward/backward.
--   Caps+1/2/3 jumps directly to monitor 1/2/3 (1 = main DP-3, 2 = top DP-2, 3 = side DP-1);
--   Caps+Shift+1/2/3 moves focused window there.
local function cycle_monitor(step)
    local active = hl.get_active_monitor()
    local available = {}
    local idx = 1
    for _, name in ipairs(monitor_order) do
        if hl.get_monitor(name) then
            available[#available + 1] = name
            if active and active.name == name then
                idx = #available
            end
        end
    end
    if #available == 0 then
        return
    end
    local next_idx = ((idx - 1 + step) % #available) + 1
    local target = available[next_idx]
    hl.dispatch(hl.dsp.focus({ monitor = target }))
    activate_monitor_glow(target)
end

hl.bind("MOD3 + Tab", function()
    cycle_monitor(1)
end)
hl.bind("MOD3 + SHIFT + Tab", function()
    cycle_monitor(-1)
end)

for idx, target in ipairs(monitor_order) do
    local key = tostring(idx)
    hl.bind("MOD3 + " .. key, function()
        if hl.get_monitor(target) then
            hl.dispatch(hl.dsp.focus({ monitor = target }))
            activate_monitor_glow(target)
        end
    end)
    hl.bind("MOD3 + SHIFT + " .. key, function()
        local ws = hl.get_active_workspace(target)
        if ws then
            hl.dispatch(hl.dsp.window.move({ workspace = ws.id }))
        end
    end)
end

-- Per-screen workspaces: Super + 1..9,0 operate on the focused monitor's 10-workspace block
local function target_ws(slot)
    local mon = hl.get_active_monitor()
    local offset = (mon and monitor_offsets[mon.name]) or 0
    return offset + slot
end

for slot = 1, 10 do
    local key = (slot == 10) and "0" or tostring(slot)
    hl.bind(mainMod .. " + " .. key, function()
        hl.dispatch(hl.dsp.focus({ workspace = target_ws(slot) }))
    end)
    hl.bind(mainMod .. " + SHIFT + " .. key, function()
        hl.dispatch(hl.dsp.window.move({ workspace = target_ws(slot) }))
    end)
end

-- Example special workspace (scratchpad)
-- hl.bind(mainMod .. " + S", hl.dsp.focus({ workspace = "special:magic" }))
-- hl.bind(mainMod .. " + SHIFT + S", hl.dsp.window.move({ workspace = "special:magic" }))

-- Scroll through existing workspaces with mainMod + scroll
-- hl.bind(mainMod .. " + mouse_down", hl.dsp.focus({ workspace = "e+1" }))
-- hl.bind(mainMod .. " + mouse_up", hl.dsp.focus({ workspace = "e-1" }))

-- Frozen-background BSP drag & live split-ratio resize binds
bsp_layout.bind_mouse(mainMod)

-- Screenshot bindings (save to ~/Screenshots + copy to clipboard)
local screenshot = config_home .. "/hypr/hypr-screenshot.sh"
hl.bind("Print", hl.dsp.exec_cmd(screenshot .. " region"))
hl.bind(mainMod .. " + Print", hl.dsp.exec_cmd(screenshot .. " full"))

-- Audio controls
hl.bind("XF86AudioRaiseVolume", hl.dsp.exec_cmd("pamixer -i 5"), { repeating = true })
hl.bind("XF86AudioLowerVolume", hl.dsp.exec_cmd("pamixer -d 5"), { repeating = true })
hl.bind("XF86AudioMute", hl.dsp.exec_cmd("pamixer -t"))

-- Brightness controls
hl.bind("XF86MonBrightnessUp", hl.dsp.exec_cmd("brightnessctl set +5%"), { repeating = true })
hl.bind("XF86MonBrightnessDown", hl.dsp.exec_cmd("brightnessctl set 5%-"), { repeating = true })

------------------------------------------------------------
-- Soundpad: play sounds through virtual mic (Super+F1 – Super+F12)
------------------------------------------------------------

for i = 1, 12 do
    hl.bind(mainMod .. " + F" .. i, hl.dsp.exec_cmd("soundpad " .. i))
end

------------------------------------------------------------
-- Autostart
------------------------------------------------------------

local xwayland_primary = config_home .. "/hypr/hypr-xwayland-primary.sh"
local function sync_xwayland_primary()
    if hl.get_monitor(primary_monitor) then
        hl.exec_cmd(xwayland_primary .. " " .. primary_monitor)
    end
end

hl.on("hyprland.start", function()
    hl.exec_cmd("waybar")
    hl.exec_cmd("swaync")
    hl.exec_cmd("awww-daemon")
    hl.exec_cmd("nm-applet --indicator")
    hl.exec_cmd("blueman-applet")

    -- Set GTK cursor theme for better app compatibility
    hl.exec_cmd("gsettings set org.gnome.desktop.interface cursor-theme 'WhiteSur-cursors'")
    hl.exec_cmd("gsettings set org.gnome.desktop.interface cursor-size 24")

    -- Set XWayland primary monitor so Wine/Proton/X11 games default to the 170 Hz display
    hl.exec_cmd(xwayland_primary .. " " .. primary_monitor)

    -- Focus the main 170 Hz monitor on startup (DRM enumerates DP-1 as ID 0 first)
    if hl.get_monitor(primary_monitor) then
        hl.dispatch(hl.dsp.focus({ monitor = primary_monitor }))
    end
end)

-- Re-apply XWayland primary monitor after hotplug or layout changes
hl.on("monitor.added", sync_xwayland_primary)
hl.on("monitor.layout_changed", sync_xwayland_primary)

-- Raise focused floating windows above other floating windows
hl.on("window.active", function(win)
    if win and win.floating then
        hl.dispatch(hl.dsp.window.bring_to_top())
    end
end)
