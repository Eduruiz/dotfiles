-- This file will not be overwritten across dots-hyprland updates.
-- The file name is for the sake of organization and does not matter
-- See the corresponding files in ~/.config/hypr/hyprland for examples

hl.on("hyprland.start", function()
    hl.exec_cmd("dropbox")
    hl.exec_cmd("systemctl --user start hyprpolkitagent")

    hl.exec_cmd("fcitx5 -d --replace")

    -- casquinha shell
    hl.exec_cmd("qs -n -c casquinha -d")

    -- Hyprland plugins built with hyprpm (scrolloverview).
    hl.exec_cmd("hyprpm reload")
end)
