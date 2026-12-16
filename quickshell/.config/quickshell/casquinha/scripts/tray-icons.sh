#!/bin/sh
# Tray icons in the theme's colors: Papirus' panel icons (made for trays,
# one per app and state) recolored into a cache folder that Tray.qml reads.
# Papirus marks each part with a KDE color class: Text becomes <text>,
# Highlight <accent>, NeutralText <warning>, PositiveText <success>,
# NegativeText <error>. index.txt lists the names. A run with the same
# colors over the same Papirus does nothing.
#
# Usage: tray-icons.sh <text> <accent> <warning> <success> <error>   (#rrggbb)

src=/usr/share/icons/Papirus/22x22/panel
sunshine=/usr/share/sunshine/web/images
dest="${XDG_CACHE_HOME:-$HOME/.cache}/casquinha/tray-icons"

[ $# -eq 5 ] || { echo "usage: $0 <text> <accent> <warning> <success> <error>" >&2; exit 1; }
for c in "$@"; do
    printf '%s' "$c" | grep -Eqx '#[0-9a-fA-F]{6}' || { echo "bad color: $c" >&2; exit 1; }
done
[ -d "$src" ] || { echo "Papirus not installed" >&2; exit 1; }

stamp="$* $(stat -c %Y "$src") $(stat -c %Y "$sunshine" 2>/dev/null)"
[ "$(cat "$dest/.stamp" 2>/dev/null)" = "$stamp" ] && exit 0

tmp="$dest.new"
rm -rf "$tmp"
mkdir -p "$tmp"
# Links stay links (relative, to the recolored files)
cp -a "$src/." "$tmp/"
find "$tmp" -type f -name '*.svg' -exec sed -i \
    -e "s/\.ColorScheme-Text { color:#[0-9a-fA-F]*; }/.ColorScheme-Text { color:$1; }/" \
    -e "s/\.ColorScheme-Highlight { color:#[0-9a-fA-F]*; }/.ColorScheme-Highlight { color:$2; }/" \
    -e "s/\.ColorScheme-NeutralText { color:#[0-9a-fA-F]*; }/.ColorScheme-NeutralText { color:$3; }/" \
    -e "s/\.ColorScheme-PositiveText { color:#[0-9a-fA-F]*; }/.ColorScheme-PositiveText { color:$4; }/" \
    -e "s/\.ColorScheme-NegativeText { color:#[0-9a-fA-F]*; }/.ColorScheme-NegativeText { color:$5; }/" {} +
# Sunshine has no Papirus icon and sends a colored picture per state: its own
# SVGs with the sun in <text> and the badge in the state's color
if [ -d "$sunshine" ]; then
    sun="s/#FDD107/$1/I; s/#F89A1C/$1/I; s/#EF3E23/$1/I; s/#F26222/$1/I"
    sed -e "$sun" "$sunshine/logo-sunshine.svg" >"$tmp/sunshine-panel.svg"
    sed -e "$sun" -e "s/#00ff00/$4/gI; s/#20d620/$4/gI" "$sunshine/sunshine-playing.svg" >"$tmp/sunshine-playing-panel.svg"
    sed -e "$sun" -e "s/#00d9ff/$2/gI; s/#20bbd6/$2/gI" "$sunshine/sunshine-pausing.svg" >"$tmp/sunshine-pausing-panel.svg"
    sed -e "$sun" -e "s/#999999/$3/gI; s/#777777/$3/gI" "$sunshine/sunshine-locked.svg" >"$tmp/sunshine-locked-panel.svg"
fi
(cd "$tmp" && ls | sed -n 's/\.svg$//p') >"$tmp/index.txt"
printf '%s\n' "$stamp" >"$tmp/.stamp"

rm -rf "$dest.old"
[ -d "$dest" ] && mv "$dest" "$dest.old"
mv "$tmp" "$dest"
rm -rf "$dest.old"
