-- This file will not be overwritten across dots-hyprland updates.
-- The file name is for the sake of organization and does not matter
-- See the corresponding files in ~/.config/hypr/hyprland for examples

hl.config({
    input = {
        kb_options = "ctrl:nocaps,compose:rctrl",
    },
    scrolling = {
        column_width = 0.95,
    },
})

-- Overview: hyprland-scroll-overview plugin (hyprpm). Super+Tab toggles it.
hl.config({
    plugin = {
        scrolloverview = {
            scale = 0.5,
            workspace_gap = 100,
            layout = "vertical",
            wallpaper = 0, -- 0: global only (2 also drew a per-workspace copy, looked cropped)
            wallpaper_layer = "auto",
            blur = false,
            shadow = {
                enabled = true,
                range = 50,
            },
        },
    },
})
