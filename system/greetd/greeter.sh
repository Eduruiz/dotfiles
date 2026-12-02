#!/bin/sh
# The greeter session greetd runs as the `greeter` user: a small Hyprland
# that runs casquinha-greeter. Clears the console and hides its cursor
# first, and sends Hyprland's output nowhere (it keeps its own log), since
# whatever is on tty1 shows for a moment when the greeter exits.
# Installed to /etc/greetd/casquinha/greeter.sh by install.sh.
printf '\033[2J\033[H\033[?25l'
exec start-hyprland -- --config /etc/greetd/casquinha/hyprland.lua >/dev/null 2>&1
