#!/bin/sh
# The boot session: greetd's autologin (initial_session) starts it once per
# boot, already locked. casquinha sees the marker, locks before anything
# shows and removes it (a restart of casquinha later doesn't lock again).
# A logout goes back to the login screen (default_session) as usual.
# Same login screen look, one compositor from boot to the desktop: the
# monitors don't lose signal as they do when the greeter's Hyprland exits.
# Installed to /etc/greetd/casquinha/session-locked.sh by install.sh.
touch "$XDG_RUNTIME_DIR/casquinha-start-locked"
exec start-hyprland >/dev/null 2>&1
