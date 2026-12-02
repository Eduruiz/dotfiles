-- This file will not be overwritten across dots-hyprland updates.
-- The file name is for the sake of organization and does not matter
-- See the corresponding files in ~/.config/hypr/hyprland for examples

local mainMod = "SUPER"
local terminal = "kitty"

-- Monitor config
hl.monitor({output = "", mode = "preferred", position = "auto", scale = 1})
hl.monitor({output = "eDP-1", disabled = true})

-- Device config
hl.device({name = "synaptics-tm3276-022", enabled = false})

-- Override end-4 defaults
hl.unbind("SUPER + Return")
hl.unbind("SUPER + E")
hl.unbind("SUPER + H")
hl.unbind("SUPER + L")
hl.unbind("SUPER + K")
hl.unbind("SUPER + J")
hl.unbind("SUPER + SHIFT + H")
hl.unbind("SUPER + SHIFT + L")
hl.unbind("SUPER + SHIFT + K")
hl.unbind("SUPER + SHIFT + J")
hl.unbind("SUPER + S")
hl.unbind("SUPER + O")
hl.unbind("SUPER + T")
hl.unbind("SUPER + X")
hl.unbind("SUPER + SHIFT + P")
hl.unbind("SUPER + Period")
hl.unbind("SUPER + D")
hl.unbind("SUPER + B")

-- Terminal
hl.bind("SUPER + Return", hl.dsp.exec_cmd(terminal))

-- Window management
hl.bind("SUPER + Q", hl.dsp.window.close())
hl.bind("SUPER + E", hl.dsp.layout("togglesplit"))

-- Toggle layout dwindle <-> scrolling for current workspace
hl.bind("SUPER + backslash", function()
    local ws = hl.get_active_workspace()
    if not ws then return end
    if ws.tiled_layout == "scrolling" then
        hl.workspace_rule({workspace = ws.name, layout = "dwindle"})
    else
        hl.workspace_rule({workspace = ws.name, layout = "scrolling"})
    end
end)

-- Focus (arrow keys)
hl.bind("SUPER + left",  hl.dsp.focus({direction = "left"}))
hl.bind("SUPER + right", hl.dsp.focus({direction = "right"}))
hl.bind("SUPER + up",    hl.dsp.focus({direction = "up"}))
hl.bind("SUPER + down",  hl.dsp.focus({direction = "down"}))

-- Focus (hjkl)
hl.bind("SUPER + h", hl.dsp.focus({direction = "left"}))
hl.bind("SUPER + l", hl.dsp.focus({direction = "right"}))
hl.bind("SUPER + k", hl.dsp.focus({direction = "up"}))
hl.bind("SUPER + j", hl.dsp.focus({direction = "down"}))

-- Move windows (hjkl)
hl.bind("SUPER + SHIFT + h", hl.dsp.window.move({direction = "left"}))
hl.bind("SUPER + SHIFT + l", hl.dsp.window.move({direction = "right"}))
hl.bind("SUPER + SHIFT + k", hl.dsp.window.move({direction = "up"}))
hl.bind("SUPER + SHIFT + j", hl.dsp.window.move({direction = "down"}))

-- Switch workspaces + move windows
for i = 1, 9 do
    hl.bind("SUPER + " .. i,         hl.dsp.focus({workspace = i}))
    hl.bind("SUPER + SHIFT + " .. i, hl.dsp.window.move({workspace = i, follow = false}))
end
hl.bind("SUPER + 0",         hl.dsp.focus({workspace = 10}))
hl.bind("SUPER + SHIFT + 0", hl.dsp.window.move({workspace = 10, follow = false}))

-- Scroll through workspaces
hl.bind("SUPER + mouse_down", hl.dsp.focus({workspace = "e+1"}))
hl.bind("SUPER + mouse_up",   hl.dsp.focus({workspace = "e-1"}))

-- Move/resize with mouse
hl.bind("SUPER + mouse:272", hl.dsp.window.drag(),   {mouse = true})
hl.bind("SUPER + mouse:273", hl.dsp.window.resize(), {mouse = true})

-- Move current workspace to next monitor
hl.bind("SUPER + X", function()
    local m = hl.get_active_monitor()
    if not m then return end
    local target = (m.name == "DP-1") and "HDMI-A-2" or "DP-1"
    hl.dispatch(hl.dsp.workspace.move({monitor = target}))
end)



-- Screenshot
hl.bind("SUPER + SHIFT + P", hl.dsp.global("casquinha:screenshot"), { description = "Utilities: Screenshot" })

-- Clipboard
hl.bind("SUPER + C", hl.dsp.exec_cmd("cliphist list | wofi --dmenu | cliphist decode | wl-copy"))

-- Lock screen
hl.bind("SUPER + SHIFT + X", hl.dsp.exec_cmd("hyprlock"))

-- Session menu
hl.bind("SUPER + SHIFT + E", hl.dsp.global("quickshell:sessionToggle"))

-- Brightness
hl.bind("XF86MonBrightnessUp",   hl.dsp.exec_cmd("brightnessctl s +5%"))
hl.bind("XF86MonBrightnessDown", hl.dsp.exec_cmd("brightnessctl s 5%-"))

-- Toggle trackpad
hl.bind("SUPER + F1", hl.dsp.exec_cmd("~/scripts/toggle-trackpad.sh"))

-- Special workspaces
hl.workspace_rule({workspace = "special:songs",      gaps_out = 150})
hl.workspace_rule({workspace = "special:telegram",   gaps_out = 50})
hl.workspace_rule({workspace = "special:dropinterm", gaps_out = 180})

hl.bind("SUPER + MINUS",         hl.dsp.workspace.toggle_special("scratch"))
hl.bind("SUPER + SHIFT + MINUS", hl.dsp.window.move({workspace = "special:scratch", follow = false}))
hl.bind("SUPER + S", function()
    if #hl.get_workspace_windows("special:songs") == 0 then
        hl.exec_cmd("gtk-launch chrome-ljkbjndfbphodmclfdpfpjddhpapgolj-Default")
    end
    hl.dispatch(hl.dsp.workspace.toggle_special("songs"))
end)
hl.bind("SUPER + O", function()
    if #hl.get_workspace_windows("special:telegram") == 0 then
        hl.exec_cmd("Telegram")
    end
    hl.dispatch(hl.dsp.workspace.toggle_special("telegram"))
end)
hl.bind("SUPER + T", function()
    if #hl.get_workspace_windows("special:dropinterm") == 0 then
        hl.exec_cmd("kitty")
    end
    hl.dispatch(hl.dsp.workspace.toggle_special("dropinterm"))
end)

-- Launcher: Super alone (press and release) opens it; Super + key does not.
-- Opens the casquinha quick launcher (was ii search). Native release bind:
-- Hyprland cancels it when another key is pressed in between.
hl.unbind("SUPER + SUPER_L")
hl.unbind("SUPER + SUPER_R")
hl.bind("SUPER + SUPER_L", hl.dsp.global("casquinha:launcher"), { release = true, description = "Shell: Toggle search" })
hl.bind("SUPER + SUPER_R", hl.dsp.global("casquinha:launcher"), { release = true })

-- Clipboard history: casquinha (was ii's overview clipboard / fuzzel fallback).
hl.unbind("SUPER + V")
hl.bind("SUPER + V", hl.dsp.global("casquinha:clipboard"), { description = "Shell: Clipboard history" })

-- casquinha replaces ii's right sidebar (Super+N: notifications) and media controls.
hl.unbind("SUPER + N")
hl.bind("SUPER + N", hl.dsp.global("casquinha:notifications"), { description = "Shell: Notifications" })
hl.unbind("SUPER + M")
hl.bind("SUPER + M", hl.dsp.global("casquinha:media"), { description = "Shell: Media player" })

-- Overview (hyprland-scroll-overview plugin) on every monitor.
hl.unbind("SUPER + Tab")
hl.bind("SUPER + Tab", function()
    hl.plugin.scrolloverview.overview("toggle all")
end, { description = "Shell: Overview" })

-- Overview keys (only while it is open). Defining this submap replaces the
-- plugin's built-in navigation and suspends normal binds, so everything used
-- inside the overview is declared here.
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
end)

-- Session menu: casquinha (was ii's session screen / wlogout fallback).
hl.unbind("CTRL + ALT + Delete")
hl.bind("CTRL + ALT + Delete", hl.dsp.global("casquinha:session"), { description = "Shell: Session menu" })

-- Screenshot / OCR: casquinha (lyne's screenshot module). Replaces ii's
-- region screenshot/OCR and end4's fallbacks (Super+Shift+X was bound twice).
hl.unbind("SUPER + SHIFT + S")
hl.bind("SUPER + SHIFT + S", hl.dsp.global("casquinha:screenshot"), { description = "Utilities: Screenshot" })
hl.unbind("SUPER + SHIFT + X")
hl.bind("SUPER + SHIFT + X", hl.dsp.global("casquinha:ocr"), { description = "Utilities: Copy text from screen (OCR)" })
-- Google Lens dropped (decision 2026-12-01).
hl.unbind("SUPER + SHIFT + A")

-- Screen recording: casquinha + gpu-screen-recorder (replaces ii's record.sh).
-- Pressing any of them again stops the recording (or click the bar indicator).
hl.unbind("SUPER + SHIFT + R")
hl.bind("SUPER + SHIFT + R", hl.dsp.global("casquinha:recordRegion"), { locked = true, description = "Utilities: Record region" })
hl.unbind("SUPER + ALT + R")
hl.bind("SUPER + ALT + R", hl.dsp.global("casquinha:recordRegion"), { locked = true })
hl.unbind("CTRL + ALT + R")
hl.bind("CTRL + ALT + R", hl.dsp.global("casquinha:recordScreen"), { locked = true, description = "Utilities: Record screen" })
hl.unbind("SUPER + SHIFT + ALT + R")
hl.bind("SUPER + SHIFT + ALT + R", hl.dsp.global("casquinha:recordScreenAudio"), { locked = true, description = "Utilities: Record screen with audio" })

-- Emoji picker: casquinha launcher "." mode (was end4's fuzzel-emoji.sh).
hl.unbind("SUPER + Period")
hl.bind("SUPER + Period", hl.dsp.global("casquinha:emoji"), { description = "Utilities: Emoji picker" })
