#!/bin/sh
# The session greetd starts after a login (casquinha-greeter launches this).
# Hyprland's output goes nowhere: on the console it would show between the
# greeter and the session. It keeps its own log in $XDG_RUNTIME_DIR/hypr.
# Installed to /etc/greetd/casquinha/session.sh by install.sh.
exec start-hyprland >/dev/null 2>&1
