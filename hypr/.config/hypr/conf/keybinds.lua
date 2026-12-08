-- Keybinds.

-- Binds with a description are listed by casquinha (keybinds panel, "?" in
-- the launcher), which runs one by its description:
--   hyprctl eval 'casquinha_run_bind("Shell: Weather forecast")'
local describedActions = {}
local bind = hl.bind
local function describedBind(keys, action, opts)
    if opts and opts.description then
        describedActions[opts.description] = action
    end
    return bind(keys, action, opts)
end
function casquinha_run_bind(description)
    local action = describedActions[description]
    if type(action) == "function" then
        action()
    elseif action then
        hl.dispatch(action)
    end
end
-- This file's hl.bind records the described ones first
local hl = setmetatable({ bind = describedBind }, { __index = hl })

local terminal = "kitty"
local browser = "gtk-launch com.google.Chrome"
local taskManager = "gnome-system-monitor"
local fileManager = "luciole"
local terminalFileManager = terminal .. " yazi"

local function shell(name)
    return hl.dsp.global("casquinha:" .. name)
end

-- Toggle a special workspace, starting its app the first time.
local function scratchApp(workspace, cmd)
    return function()
        if #hl.get_workspace_windows("special:" .. workspace) == 0 then
            hl.exec_cmd(cmd)
        end
        hl.dispatch(hl.dsp.workspace.toggle_special(workspace))
    end
end

------------------------------------------------------------------ Shell (casquinha)

-- Super alone (press and release) opens the launcher; Hyprland cancels the
-- release bind when another key is pressed in between.
hl.bind("SUPER + SUPER_L", shell("launcher"), { release = true, description = "Shell: Launcher" })
hl.bind("SUPER + SUPER_R", shell("launcher"), { release = true })
hl.bind("SUPER + V", shell("clipboard"), { description = "Shell: Clipboard history" })
hl.bind("SUPER + Period", shell("emoji"), { description = "Shell: Emoji picker" })
hl.bind("SUPER + N", shell("notifications"), { description = "Shell: Notifications" })
hl.bind("SUPER + Comma", shell("quicksettings"), { description = "Shell: Quick settings" })
hl.bind("SUPER + C", shell("settings"), { description = "Shell: Settings" })
hl.bind("SUPER + M", shell("media"), { description = "Shell: Media player" })
hl.bind("SUPER + U", shell("updates"), { description = "Shell: Updates" })
hl.bind("SUPER + D", shell("weather"), { description = "Shell: Weather forecast" })
hl.bind("SUPER + Slash", shell("keybinds"), { description = "Shell: Keybinds" })
hl.bind("CTRL + ALT + Delete", shell("session"), { description = "Shell: Session menu" })
hl.bind("SUPER + SHIFT + E", shell("session"))
-- `qs kill` returns before the old instance exits and `-n` refuses to start
-- next to it, so wait (up to 5 s) for it to go away.
local restartShell = "qs kill -c casquinha; for i in $(seq 50); do qs list -c casquinha | grep -q Instance || break; sleep 0.1; done; qs -n -c casquinha -d"
hl.bind("CTRL + SUPER + R", hl.dsp.exec_cmd(restartShell),
    { description = "Shell: Restart" })

-- Screenshots and OCR. A function: the overview's submap binds them too, so
-- they work with the overview open.
local grimFocused = "grim -o \"$(hyprctl activeworkspace -j | jq -r '.monitor')\""
local function captureBinds()
    hl.bind("SUPER + SHIFT + S", shell("screenshot"), { description = "Utilities: Screenshot" })
    hl.bind("SUPER + SHIFT + P", shell("screenshot"))
    hl.bind("SUPER + SHIFT + X", shell("ocr"), { description = "Utilities: Copy text from screen (OCR)" })
    -- Full-screen screenshot of the focused monitor
    hl.bind("Print", hl.dsp.exec_cmd(grimFocused .. " - | wl-copy"),
        { locked = true, description = "Utilities: Screenshot >> clipboard" })
    hl.bind("CTRL + Print", hl.dsp.exec_cmd(
        "mkdir -p \"$(xdg-user-dir PICTURES)/Screenshots\" && " .. grimFocused ..
        " - | tee \"$(xdg-user-dir PICTURES)/Screenshots/Screenshot_$(date '+%Y-%m-%d_%H.%M.%S').png\" | wl-copy"
    ), { locked = true, description = "Utilities: Screenshot >> clipboard & file" })
end

------------------------------------------------------------------ Overview (scrolloverview plugin)

hl.bind("SUPER + Tab", function()
    hl.plugin.scrolloverview.overview("toggle all")
end, { description = "Shell: Overview" })

-- Keys while the overview is open. Defining this submap replaces the plugin's
-- built-in navigation and suspends normal binds, so everything used inside the
-- overview is declared here.
hl.define_submap("scrolloverview", function()
    local nav = hl.plugin.scrolloverview.navigate
    hl.bind("SUPER + H", nav("left"))
    hl.bind("SUPER + L", nav("right"))
    hl.bind("SUPER + K", nav("up"))
    hl.bind("SUPER + J", nav("down"))
    hl.bind("left", nav("left"))
    hl.bind("right", nav("right"))
    hl.bind("up", nav("up"))
    hl.bind("down", nav("down"))
    hl.bind("return", hl.plugin.scrolloverview.overview("select"))
    hl.bind("escape", hl.plugin.scrolloverview.overview("off"))
    hl.bind("SUPER + Tab", hl.plugin.scrolloverview.overview("off"))
    hl.bind("mouse:272", function()
        hl.plugin.scrolloverview.overview("select")
        hl.plugin.scrolloverview.window("select")
        hl.plugin.scrolloverview.overview("off")
    end, { mouse = true })
    hl.bind("mouse:274", hl.plugin.scrolloverview.window("close"), { mouse = true })
    captureBinds()
end)

------------------------------------------------------------------ Utilities

captureBinds()
hl.bind("SUPER + SHIFT + C", hl.dsp.exec_cmd("hyprpicker -a"), { description = "Utilities: Pick color >> clipboard" })

-- Screen recording (gpu-screen-recorder); pressing again stops it
hl.bind("SUPER + SHIFT + R", shell("recordRegion"), { locked = true, description = "Utilities: Record region" })
hl.bind("SUPER + ALT + R", shell("recordRegion"), { locked = true })
hl.bind("CTRL + ALT + R", shell("recordScreen"), { locked = true, description = "Utilities: Record screen" })
hl.bind("SUPER + SHIFT + ALT + R", shell("recordScreenAudio"),
    { locked = true, description = "Utilities: Record screen with audio" })

-- Zoom
local function zoom(step)
    local value = hl.get_config("cursor:zoom_factor") + step
    hl.config({ cursor = { zoom_factor = math.max(1.0, math.min(3.0, value)) } })
end
hl.bind("SUPER + Equal", function() zoom(0.3) end, { repeating = true, description = "Screen: Zoom in" })
hl.bind("CTRL + SUPER + Minus", function() zoom(-0.3) end, { repeating = true, description = "Screen: Zoom out" })
hl.bind("SUPER + code:86", function() zoom(0.3) end, { repeating = true }) -- keypad +
hl.bind("SUPER + code:82", function() zoom(-0.3) end, { repeating = true }) -- keypad -

-- Trackpad on/off
hl.bind("SUPER + F1", hl.dsp.exec_cmd("~/scripts/toggle-trackpad.sh"), { description = "Utilities: Toggle trackpad" })

------------------------------------------------------------------ Media / hardware keys

local mediaNext = "playerctl next || playerctl position `bc <<< \"100 * $(playerctl metadata mpris:length) / 1000000 / 100\"`"
hl.bind("XF86AudioRaiseVolume", hl.dsp.exec_cmd("wpctl set-volume @DEFAULT_AUDIO_SINK@ 2%+ -l 1.5"),
    { locked = true, repeating = true })
hl.bind("XF86AudioLowerVolume", hl.dsp.exec_cmd("wpctl set-volume @DEFAULT_AUDIO_SINK@ 2%-"),
    { locked = true, repeating = true })
hl.bind("XF86AudioMute", hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_SINK@ toggle"), { locked = true })
hl.bind("XF86AudioMicMute", hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_SOURCE@ toggle"), { locked = true })
hl.bind("ALT + XF86AudioMute", hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_SOURCE@ toggle"), { locked = true })
hl.bind("XF86AudioPlay", hl.dsp.exec_cmd("playerctl play-pause"), { locked = true })
hl.bind("XF86AudioPause", hl.dsp.exec_cmd("playerctl play-pause"), { locked = true })
hl.bind("XF86AudioNext", hl.dsp.exec_cmd(mediaNext), { locked = true })
hl.bind("XF86AudioPrev", hl.dsp.exec_cmd("playerctl previous"), { locked = true })
hl.bind("XF86MonBrightnessUp", hl.dsp.exec_cmd("brightnessctl s +5%"), { locked = true, repeating = true })
hl.bind("XF86MonBrightnessDown", hl.dsp.exec_cmd("brightnessctl s 5%-"), { locked = true, repeating = true })

hl.bind("SUPER + SHIFT + N", hl.dsp.exec_cmd(mediaNext), { locked = true, description = "Media: Next track" })
hl.bind("SUPER + SHIFT + B", hl.dsp.exec_cmd("playerctl previous"), { locked = true, description = "Media: Previous track" })
hl.bind("SUPER + SHIFT + M", hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_SINK@ toggle"),
    { locked = true, description = "Media: Toggle mute" })
hl.bind("SUPER + ALT + M", hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_SOURCE@ toggle"),
    { locked = true, description = "Media: Toggle mic" })
hl.bind("SUPER + SHIFT + ALT + mouse:275", hl.dsp.exec_cmd("playerctl previous"))
hl.bind("SUPER + SHIFT + ALT + mouse:276", hl.dsp.exec_cmd(mediaNext))

------------------------------------------------------------------ Windows

hl.bind("SUPER + Q", hl.dsp.window.close(), { description = "Window: Close" })
hl.bind("SUPER + SHIFT + ALT + Q", hl.dsp.exec_cmd("hyprctl kill"), { description = "Window: Kill (click)" })

hl.bind("SUPER + mouse:272", hl.dsp.window.drag(), { mouse = true, description = "Window: Move" })
hl.bind("SUPER + mouse:274", hl.dsp.window.drag(), { mouse = true })
hl.bind("SUPER + mouse:273", hl.dsp.window.resize(), { mouse = true, description = "Window: Resize" })

-- Focus / move: arrows and hjkl
for key, dir in pairs({ Left = "left", Right = "right", Up = "up", Down = "down", h = "left", l = "right", k = "up", j = "down" }) do
    hl.bind("SUPER + " .. key, hl.dsp.focus({ direction = dir }))
    hl.bind("SUPER + SHIFT + " .. key, hl.dsp.window.move({ direction = dir }))
end
hl.bind("SUPER + BracketLeft", hl.dsp.focus({ direction = "l" }))
hl.bind("SUPER + BracketRight", hl.dsp.focus({ direction = "r" }))

-- Layout
-- togglesplit only exists in dwindle (it errors on scrolling workspaces)
hl.bind("SUPER + E", function()
    local ws = hl.get_active_workspace()
    if ws and ws.tiled_layout == "dwindle" then
        hl.dispatch(hl.dsp.layout("togglesplit"))
    end
end, { description = "Window: Toggle split" })
hl.bind("SUPER + Semicolon", hl.dsp.layout("splitratio -0.1"), { repeating = true, description = "Window: Shrink split" })
hl.bind("SUPER + Apostrophe", hl.dsp.layout("splitratio +0.1"), { repeating = true, description = "Window: Grow split" })
-- dwindle <-> scrolling for the current workspace
hl.bind("SUPER + backslash", function()
    local ws = hl.get_active_workspace()
    if not ws then return end
    hl.workspace_rule({ workspace = ws.name, layout = ws.tiled_layout == "scrolling" and "dwindle" or "scrolling" })
end, { description = "Window: Toggle dwindle/scrolling" })

-- State
hl.bind("SUPER + ALT + Space", hl.dsp.window.float({ action = "toggle" }), { description = "Window: Float/Tile" })
hl.bind("SUPER + F", hl.dsp.window.fullscreen({ mode = "fullscreen", action = "toggle" }),
    { description = "Window: Fullscreen" })
hl.bind("SUPER + ALT + F", hl.dsp.window.fullscreen_state({ internal = 0, client = 3, action = "toggle" }),
    { description = "Window: Fullscreen spoof" })
hl.bind("SUPER + P", hl.dsp.window.pin(), { description = "Window: Pin" })

------------------------------------------------------------------ Workspaces

-- Super+N focus, Super+Shift+N / Super+Alt+N send (number row and keypad)
local numpad = { 87, 88, 89, 83, 84, 85, 79, 80, 81, 90 }
for i = 1, 10 do
    local key = tostring(i % 10)
    hl.bind("SUPER + " .. key, hl.dsp.focus({ workspace = i }))
    hl.bind("SUPER + code:" .. numpad[i], hl.dsp.focus({ workspace = i }))
    hl.bind("SUPER + SHIFT + " .. key, hl.dsp.window.move({ workspace = i, follow = false }))
    hl.bind("SUPER + ALT + " .. key, hl.dsp.window.move({ workspace = i, follow = false }))
    hl.bind("SUPER + ALT + code:" .. numpad[i], hl.dsp.window.move({ workspace = i, follow = false }))
end

-- Relative
hl.bind("SUPER + mouse_down", hl.dsp.focus({ workspace = "e+1" }))
hl.bind("SUPER + mouse_up", hl.dsp.focus({ workspace = "e-1" }))
hl.bind("CTRL + SUPER + mouse_down", hl.dsp.focus({ workspace = "r+1" }))
hl.bind("CTRL + SUPER + mouse_up", hl.dsp.focus({ workspace = "r-1" }))
hl.bind("CTRL + SUPER + Left", hl.dsp.focus({ workspace = "r-1" }), { description = "Workspace: Focus left" })
hl.bind("CTRL + SUPER + Right", hl.dsp.focus({ workspace = "r+1" }), { description = "Workspace: Focus right" })
hl.bind("CTRL + SUPER + ALT + Left", hl.dsp.focus({ workspace = "m-1" }))
hl.bind("CTRL + SUPER + ALT + Right", hl.dsp.focus({ workspace = "m+1" }))
hl.bind("SUPER + Page_Down", hl.dsp.focus({ workspace = "r+1" }), { description = "Workspace: Next" })
hl.bind("SUPER + Page_Up", hl.dsp.focus({ workspace = "r-1" }), { description = "Workspace: Previous" })
hl.bind("CTRL + SUPER + BracketLeft", hl.dsp.focus({ workspace = "-1" }))
hl.bind("CTRL + SUPER + BracketRight", hl.dsp.focus({ workspace = "+1" }))
hl.bind("CTRL + SUPER + Up", hl.dsp.focus({ workspace = "r-5" }))
hl.bind("CTRL + SUPER + Down", hl.dsp.focus({ workspace = "r+5" }))

hl.bind("SUPER + SHIFT + mouse_down", hl.dsp.window.move({ workspace = "r+1" }))
hl.bind("SUPER + SHIFT + mouse_up", hl.dsp.window.move({ workspace = "r-1" }))
hl.bind("SUPER + SHIFT + Page_Down", hl.dsp.window.move({ workspace = "r+1" }), { description = "Window: Send to workspace right" })
hl.bind("SUPER + SHIFT + Page_Up", hl.dsp.window.move({ workspace = "r-1" }), { description = "Window: Send to workspace left" })
hl.bind("CTRL + SUPER + SHIFT + Right", hl.dsp.window.move({ workspace = "r+1" }))
hl.bind("CTRL + SUPER + SHIFT + Left", hl.dsp.window.move({ workspace = "r-1" }))

-- Move the current workspace to the other monitor
hl.bind("SUPER + X", function()
    local m = hl.get_active_monitor()
    if not m then return end
    hl.dispatch(hl.dsp.workspace.move({ monitor = (m.name == "DP-1") and "HDMI-A-2" or "DP-1" }))
end, { description = "Workspace: Move to other monitor" })

-- Special workspaces
hl.bind("SUPER + Minus", hl.dsp.workspace.toggle_special("scratch"), { description = "Workspace: Scratchpad" })
hl.bind("SUPER + SHIFT + Minus", hl.dsp.window.move({ workspace = "special:scratch", follow = false }),
    { description = "Window: Send to scratchpad" })
hl.bind("SUPER + mouse:275", hl.dsp.workspace.toggle_special("special"))
hl.bind("CTRL + SUPER + S", hl.dsp.workspace.toggle_special("special"), { description = "Workspace: Special" })
hl.bind("SUPER + ALT + S", hl.dsp.window.move({ workspace = "special:special", follow = false }),
    { description = "Window: Send to special" })
hl.bind("SUPER + S", scratchApp("songs", "gtk-launch chrome-ljkbjndfbphodmclfdpfpjddhpapgolj-Default"),
    { description = "Workspace: Music" })
hl.bind("SUPER + O", scratchApp("telegram", "Telegram"), { description = "Workspace: Telegram" })
hl.bind("SUPER + T", scratchApp("dropinterm", terminal), { description = "Workspace: Drop-down terminal" })

------------------------------------------------------------------ Apps

hl.bind("SUPER + Return", hl.dsp.exec_cmd(terminal), { description = "App: Terminal" })
hl.bind("CTRL + ALT + T", hl.dsp.exec_cmd(terminal))
hl.bind("SUPER + W", hl.dsp.exec_cmd(browser), { description = "App: Browser" })
hl.bind("SUPER + SHIFT + W", hl.dsp.exec_cmd("skwd-wall-v2"), { description = "App: Wallpaper picker" })
hl.bind("SUPER + B", hl.dsp.exec_cmd(fileManager), { description = "App: Browse files" })
hl.bind("SUPER + ALT + B", hl.dsp.exec_cmd(terminalFileManager), { description = "App: Browse files (yazi)" })
hl.bind("CTRL + SHIFT + Escape", hl.dsp.exec_cmd(taskManager), { description = "App: Task manager" })

------------------------------------------------------------------ Session

hl.bind("CTRL + SHIFT + ALT + SUPER + Delete", hl.dsp.exec_cmd("systemctl poweroff || loginctl poweroff"))

-- Virtual machines: Super+Alt+F1 suspends every other bind until pressed again
hl.define_submap("virtual-machine", function()
    hl.bind("SUPER + ALT + F1", function()
        local current = hl.get_current_submap()
        if current == "virtual-machine" then
            hl.dispatch(hl.dsp.exec_cmd("notify-send 'Exited Virtual Machine submap' 'Keybinds re-enabled' -a 'Hyprland'"))
            hl.dispatch(hl.dsp.submap("reset"))
        elseif current == "" then
            hl.dispatch(hl.dsp.exec_cmd("notify-send 'Entered Virtual Machine submap' 'Keybinds disabled. Hit Super+Alt+F1 to escape' -a 'Hyprland'"))
            hl.dispatch(hl.dsp.submap("virtual-machine"))
        end
    end, { submap_universal = true, description = "Utilities: Virtual machine mode (binds off)" })
end)
