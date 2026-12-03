#!/bin/sh
# The poster of a video wallpaper: its first frame, full size, as a JPEG.
# It stands for the video wherever a still is needed (colors from matugen,
# the picker's thumbnail, the login screen) and shows while the video
# loads. Made once, again when the video changes.
#
# Usage: wallpaper-poster.sh <video>   prints the poster's path
#
# The name is the md5 of the video's path, as WallpaperService.poster()
# works it out on its side.

video="$1"
[ -f "$video" ] || exit 1

cache="${XDG_CACHE_HOME:-$HOME/.cache}/casquinha/posters"
mkdir -p "$cache"
poster="$cache/$(printf %s "$video" | md5sum | cut -d" " -f1).jpg"

if [ ! -s "$poster" ] || [ "$video" -nt "$poster" ]; then
    ffmpeg -loglevel error -y -i "$video" -frames:v 1 -q:v 2 "$poster.tmp.jpg" </dev/null &&
        mv -f "$poster.tmp.jpg" "$poster" || exit 1
fi
printf '%s\n' "$poster"
