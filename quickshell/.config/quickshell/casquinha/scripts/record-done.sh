#!/bin/sh
# After a screen recording: a notification with a thumbnail of the video,
# its length, size and folder, and actions Open / Folder / Copy / Delete.
# Copy puts the file on the clipboard (text/uri-list), to paste in a chat
# or a file manager. Usage: record-done.sh <file.mp4>

file="$1"
[ -s "$file" ] || exit 0

cache="${XDG_CACHE_HOME:-$HOME/.cache}/quickshell/recordings"
mkdir -p "$cache"
thumb="$cache/$(basename "$file" .mp4).png"
ffmpeg -loglevel error -y -ss 0.5 -i "$file" -frames:v 1 -vf "scale=480:-2" "$thumb" 2>/dev/null ||
    ffmpeg -loglevel error -y -i "$file" -frames:v 1 -vf "scale=480:-2" "$thumb" 2>/dev/null

seconds="$(ffprobe -v error -show_entries format=duration -of csv=p=0 "$file" 2>/dev/null | cut -d. -f1)"
seconds="${seconds:-0}"
length="$((seconds / 60)):$(printf '%02d' $((seconds % 60)))"
size="$(du -h "$file" | cut -f1)B"
shown="$(dirname "$file" | sed "s|^$HOME|~|")"

notify() {
    set -- -a "Screen recording" -i "${thumb:-media-record}" -h string:image-path:"$thumb" "$@"
    timeout 1h notify-send -p ${id:+-r "$id"} "$@"
}

id=""
title="Recording saved"
while :; do
    reply="$(notify -A "default=Open" -A "open=Open" -A "folder=Folder" -A "copy=Copy" -A "delete=Delete" \
        "$title" "$length · $size
$shown/$(basename "$file")")"
    id="$(printf '%s\n' "$reply" | sed -n 1p)"
    choice="$(printf '%s\n' "$reply" | sed -n 2p)"

    case "$choice" in
    default | open)
        xdg-open "$file" >/dev/null 2>&1 &
        break
        ;;
    folder)
        gdbus call --session --dest org.freedesktop.FileManager1 \
            --object-path /org/freedesktop/FileManager1 \
            --method org.freedesktop.FileManager1.ShowItems "['file://$file']" "" >/dev/null 2>&1 ||
            xdg-open "$(dirname "$file")" >/dev/null 2>&1 &
        break
        ;;
    copy)
        printf 'file://%s\n' "$file" | wl-copy --type text/uri-list
        title="Recording copied"
        ;;
    delete)
        rm -f "$file" "$thumb"
        notify-send -a "Screen recording" -r "$id" "Recording deleted" "$(basename "$file")"
        break
        ;;
    *)
        break
        ;;
    esac
done
