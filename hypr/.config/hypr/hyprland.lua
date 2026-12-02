-- Hyprland (Lua config, 0.57+).
-- Defaults adapted from end4/dots-hyprland (GPL-3); shell is casquinha (Quickshell).

HOME = os.getenv("HOME")

require("conf.env")
require("conf.monitors")
require("conf.general")
require("conf.rules")
require("conf.keybinds")
require("conf.execs")
