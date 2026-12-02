# Login environment (sourced by greetd before the session starts).
#
# Input method (fcitx5, Japanese input): Hyprland's conf/env.lua sets
# QT_IM_MODULE and XMODIFIERS. GTK_IM_MODULE stays unset so GTK apps use the
# Wayland text-input protocol: https://fcitx-im.org/wiki/Using_Fcitx_5_on_Wayland
export QT_IM_MODULE=fcitx
export XMODIFIERS=@im=fcitx
# kitty (GLFW) talks to fcitx5 through its IBus frontend
export GLFW_IM_MODULE=ibus
