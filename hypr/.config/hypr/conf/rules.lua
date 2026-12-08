-- Window, workspace and layer rules.

-- No blur behind windows (blur is for layers)
hl.window_rule({ match = { class = ".*" }, no_blur = true })
hl.window_rule({ match = { float = 0 }, no_shadow = true })

-- Apps don't maximize themselves (kitty asks to on start, covering the
-- tiles); Super+F fullscreen is unaffected
hl.window_rule({ match = { class = ".*" }, suppress_event = "maximize" })

-- Inactive windows slightly transparent, except calls/chat
hl.window_rule({ match = { class = ".*" }, opacity = "1 0.9" })
hl.window_rule({ match = { class = "^(discord)$" }, opacity = "1.0 override 1.0 override" })
hl.window_rule({ match = { class = "^(discord)$" }, no_dim = true })
hl.window_rule({ match = { title = ".*(Meet|Microsoft Teams).*" }, opacity = "1.0 override 1.0 override" })
hl.window_rule({ match = { title = ".*(Meet|Microsoft Teams).*" }, no_dim = true })

-- Pinned windows get a visible border
hl.window_rule({ match = { pin = 1 }, border_color = "rgba(afc6ffAA) rgba(afc6ff77)" })

-- File dialogs: floating, centered
for _, title in ipairs({
    "^(Open File)(.*)$",
    "^(Select a File)(.*)$",
    "^(Open Folder)(.*)$",
    "^(Save As)(.*)$",
    "^(Library)(.*)$",
    "^(File Upload)(.*)$",
    "^(.*)(wants to save)$",
    "^(.*)(wants to open)$",
}) do
    hl.window_rule({ match = { title = title }, float = true })
    hl.window_rule({ match = { title = title }, center = true })
end

hl.window_rule({ match = { class = "^(nm-connection-editor)$" }, float = true })
hl.window_rule({ match = { class = "^(nm-connection-editor)$" }, size = "monitor_w*0.45 monitor_h*0.45" })
hl.window_rule({ match = { class = "^(nm-connection-editor)$" }, center = true })

-- casquinha updates terminal (pacman/flatpak output, sudo prompt)
hl.window_rule({ match = { class = "^(casquinha-updates)$" }, float = true })
-- Same size as the drop-down terminal (special:dropinterm, gaps_out 180)
hl.window_rule({ match = { class = "^(casquinha-updates)$" }, size = "monitor_w-360 monitor_h-400" })
hl.window_rule({ match = { class = "^(casquinha-updates)$" }, center = true })

-- casquinha Settings: floats at the size it asks for, centered
hl.window_rule({ match = { class = "^(org\\.quickshell)$", title = "^(casquinha Settings)$" }, float = true })
hl.window_rule({ match = { class = "^(org\\.quickshell)$", title = "^(casquinha Settings)$" }, center = true })

-- Picture-in-picture: small, pinned, bottom right
local pip = "^([Pp]icture[-\\s]?[Ii]n[-\\s]?[Pp]icture)(.*)$"
hl.window_rule({ match = { title = pip }, float = true })
hl.window_rule({ match = { title = pip }, pin = true })
hl.window_rule({ match = { title = pip }, keep_aspect_ratio = true })
hl.window_rule({ match = { title = pip }, size = "monitor_w*0.25 monitor_h*0.25" })
hl.window_rule({ match = { title = pip }, move = "monitor_w*0.73 monitor_h*0.72" })

-- Browser "is sharing your screen" bar: pinned at the bottom
local sharing = ".*is sharing (a window|your screen).*"
hl.window_rule({ match = { title = sharing }, float = true })
hl.window_rule({ match = { title = sharing }, pin = true })
hl.window_rule({ match = { title = sharing }, move = "monitor_w*.5-window_w*.5 monitor_h-window_h-12" })

-- Games: allow tearing
hl.window_rule({ match = { title = ".*\\.exe" }, immediate = true })
hl.window_rule({ match = { title = ".*minecraft.*" }, immediate = true })
hl.window_rule({ match = { class = "^(steam_app).*" }, immediate = true })

-- App-specific
hl.window_rule({ match = { class = "^(Spotify)$" }, border_color = "rgba(683B8211) rgba(683B8211) 45deg" })

-- Waydroid
for _, class in ipairs({ "^(Waydroid)$", "^(waydroid%..*)$" }) do
    hl.window_rule({ match = { class = class }, float = true })
    hl.window_rule({ match = { class = class }, size = { 720, 1280 } })
    hl.window_rule({ match = { class = class }, center = true })
end

-- XWayland video bridge (screen sharing): invisible
hl.window_rule({
    name = "xwayland-bridge",
    match = { class = "^(xwaylandvideobridge)$" },
    opacity = "0.0 override",
    no_anim = true,
    no_initial_focus = true,
    max_size = { 1, 1 },
    no_blur = true,
})

-- satty (screenshot editor): floating, centered, comfortable size
hl.window_rule({ match = { class = "^(com.gabm.satty)$" }, float = true })
hl.window_rule({ match = { class = "^(com.gabm.satty)$" }, size = { 1400, 860 } })
hl.window_rule({ match = { class = "^(com.gabm.satty)$" }, center = true })

-- Workspaces
hl.workspace_rule({ workspace = 8, layout = "scrolling" })
hl.workspace_rule({ workspace = "special:special", gaps_out = 30 })
hl.workspace_rule({ workspace = "special:songs", gaps_out = 150 })
hl.workspace_rule({ workspace = "special:telegram", gaps_out = 50 })
hl.workspace_rule({ workspace = "special:dropinterm", gaps_out = 180 })

-- Layers
hl.layer_rule({ match = { namespace = ".*" }, xray = true })
hl.layer_rule({ match = { namespace = "selection" }, no_anim = true }) -- slurp
hl.layer_rule({ match = { namespace = "hyprpicker" }, no_anim = true })
hl.layer_rule({ match = { namespace = "gtk4-layer-shell" }, no_anim = true })
hl.layer_rule({ match = { namespace = "gtk-layer-shell" }, blur = true })
hl.layer_rule({ match = { namespace = "gtk-layer-shell" }, ignore_alpha = 0 })
-- casquinha: its overlays animate themselves; Hyprland's layer animation on
-- top makes them look stuck/transparent while opening.
hl.layer_rule({ match = { namespace = "casquinha-.*" }, no_anim = true })
hl.layer_rule({ match = { namespace = "skwd-.*" }, no_anim = true }) -- skwd-wall: its own transitions
