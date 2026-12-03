pragma Singleton
pragma ComponentBehavior: Bound

// Wallpapers available to pick (images and videos in wallpaper.folder,
// default ~/Wallpapers) and how the wallpaper fits the screen
// (wallpaper.fill: cover | contain | stretch | center, like CSS
// background-size). The current wallpaper itself is ThemeService.wallpaper.
//
// A video plays muted and in a loop (components/WallpaperView). Its poster,
// the first frame (scripts/wallpaper-poster.sh), stands for it wherever a
// still is needed: colors, thumbnails, the login screen.

import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    readonly property string folder: Settings.get("wallpaper.folder", "") || Quickshell.env("HOME") + "/Wallpapers"
    readonly property string fill: Settings.get("wallpaper.fill", "cover")

    // Absolute paths, sorted by name (videos too)
    property var images: []

    readonly property string posterScript: Qt.resolvedUrl("../scripts/wallpaper-poster.sh").toString().replace("file://", "")
    readonly property string posterDir: (Quickshell.env("XDG_CACHE_HOME") || Quickshell.env("HOME") + "/.cache") + "/casquinha/posters"

    function isVideo(path: string): bool {
        return /\.(mp4|m4v|webm|mkv|mov)$/i.test(path);
    }

    // Where wallpaper-poster.sh puts a video's poster (the md5 of its path)
    function poster(path: string): string {
        return `${posterDir}/${Qt.md5(path)}.jpg`;
    }

    // The image to show for a wallpaper: itself, or a video's poster
    function still(path: string): string {
        return isVideo(path) ? poster(path) : path;
    }

    readonly property var fills: [
        {
            key: "cover",
            label: "Cover"
        },
        {
            key: "contain",
            label: "Contain"
        },
        {
            key: "stretch",
            label: "Stretch"
        },
        {
            key: "center",
            label: "Center"
        }
    ]

    // Image.fillMode for a fill key
    function fillMode(key: string): int {
        return ({
                contain: Image.PreserveAspectFit,
                stretch: Image.Stretch,
                center: Image.Pad
            })[key] ?? Image.PreserveAspectCrop;
    }

    function setFill(key: string): void {
        Settings.set("wallpaper.fill", key);
    }

    function refresh(): void {
        lister.running = true;
    }

    onFolderChanged: refresh()
    Component.onCompleted: refresh()

    // Files whose content is an image (names don't always have an extension)
    // or a video with a known extension (isVideo), whose posters are made
    // before the list comes back
    Process {
        id: lister
        command: ["sh", "-c", 'find "$1" -maxdepth 1 -type f -exec file --mime-type -0 {} + 2>/dev/null | tr "\\0" "\\t" | sort | while IFS="$(printf "\\t")" read -r f mime; do
    case "$mime" in
    *image/*) echo "$f" ;;
    *video/*) case "$f" in *.[mM][pP]4 | *.[mM]4[vV] | *.[wW][eE][bB][mM] | *.[mM][kK][vV] | *.[mM][oO][vV]) "$2" "$f" >/dev/null && echo "$f" ;; esac ;;
    esac
done', "sh", root.folder, root.posterScript]
        // A list that didn't change is kept: a new one would rebuild the
        // picker's tiles and decode every thumbnail again
        stdout: StdioCollector {
            onStreamFinished: {
                const list = text.split("\n").filter(l => l !== "");
                if (list.join("\n") !== root.images.join("\n"))
                    root.images = list;
            }
        }
    }
}
