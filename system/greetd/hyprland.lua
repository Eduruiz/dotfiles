-- Hyprland for the login screen: greetd runs it as the `greeter` user, it
-- runs casquinha-greeter and exits when the greeter does (after a login,
-- greetd then starts the real session).
-- Installed to /etc/greetd/casquinha/hyprland.lua by install.sh.

-- The session's own monitor rules (copied by install.sh), so the login screen
-- uses the same outputs and layout.
require("conf.monitors")

-- Bibata, copied next to this file (the greeter can't read ~/.local/share/icons)
hl.env("XCURSOR_PATH", "/etc/greetd/casquinha/icons")
hl.env("XCURSOR_THEME", "Bibata-Modern-Classic")
hl.env("XCURSOR_SIZE", "24")
hl.env("QT_QPA_PLATFORM", "wayland")

hl.config({
    input = {
        kb_layout = "us",
        kb_options = "ctrl:nocaps,compose:rctrl",
        numlock_by_default = true,
        repeat_delay = 250,
        repeat_rate = 35,
    },
    animations = {
        enabled = false,
    },
    misc = {
        background_color = "rgba(000000FF)", -- black, like the console and the greeter's fade
        disable_hyprland_logo = true,
        disable_splash_rendering = true,
    },
    ecosystem = {
        no_update_news = true,
        no_donation_nag = true,
    },
})

hl.on("hyprland.start", function()
    hl.exec_cmd("hyprctl setcursor Bibata-Modern-Classic 24")
    hl.exec_cmd("qs -p /etc/greetd/casquinha/greeter; hyprctl dispatch 'hl.dsp.exit()'")
end)
