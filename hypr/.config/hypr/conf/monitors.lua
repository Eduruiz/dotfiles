-- Monitors and input devices.

hl.monitor({ output = "", mode = "preferred", position = "auto", scale = 1 })
hl.monitor({ output = "eDP-1", disabled = true })

-- ThinkPad trackpad off (toggle: Super+F1)
hl.device({ name = "synaptics-tm3276-022", enabled = false })
