pragma Singleton
pragma ComponentBehavior: Bound

// Wallpapers available to pick (images in wallpaper.folder, default
// ~/Wallpapers) and how the wallpaper fits the screen (wallpaper.fill:
// cover | contain | stretch | center, like CSS background-size). The
// current wallpaper itself is ThemeService.wallpaper.

import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    readonly property string folder: Settings.get("wallpaper.folder", "") || Quickshell.env("HOME") + "/Wallpapers"
    readonly property string fill: Settings.get("wallpaper.fill", "cover")

    // Absolute paths, sorted by name
    property var images: []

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
    Process {
        id: lister
        command: ["sh", "-c", 'find "$1" -maxdepth 1 -type f -exec file --mime-type -0 {} + 2>/dev/null | tr "\\0" "\\t" | awk -F "\\t" "\\$2 ~ /image\\// { print \\$1 }" | sort', "sh", root.folder]
        stdout: StdioCollector {
            onStreamFinished: root.images = text.split("\n").filter(l => l !== "")
        }
    }
}
