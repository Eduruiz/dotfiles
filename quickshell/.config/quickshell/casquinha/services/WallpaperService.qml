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

    // Engine (wallpaper.engine): "casquinha" draws it (modules/background),
    // "skwd" hands it to skwd-wall (skwd-walld draws it, with its own
    // transitions). skwd-wall gives the path back through a post-processing
    // command (`qs -c casquinha ipc call theme wallpaper %path%` in its
    // config), so ThemeService.wallpaper, the colors, the lock screen and the
    // login screen follow it either way.
    readonly property string engine: Settings.get("wallpaper.engine", "casquinha")
    // null until checked; false (not installed) falls back to casquinha
    property var skwdInstalled: null
    readonly property bool useSkwd: engine === "skwd" && skwdInstalled !== false
    // An engine switch is running (start/stop skwd-walld)
    property bool switching: false

    // A wallpaper picked in the shell
    function pick(path: string): void {
        if (useSkwd)
            Quickshell.execDetached(["skwd-helm", "apply", path]);
        else
            ThemeService.setWallpaper(path);
    }

    function openSkwd(): void {
        Quickshell.execDetached(["skwd-wall-v2"]);
    }

    // To skwd: skwd-walld comes up and shows the current wallpaper before
    // casquinha's background goes. Back: casquinha's comes up first, then
    // skwd-walld stops. Either way there is no moment without a wallpaper.
    function setEngine(key: string): void {
        if (switching || key === engine)
            return;
        switching = true;
        if (key === "skwd") {
            toSkwd.running = true;
        } else {
            Settings.set("wallpaper.engine", "casquinha");
            stopSkwd.restart();
        }
    }

    Process {
        id: toSkwd
        // The daemon takes a moment to answer after it starts
        command: ["sh", "-c", 'systemctl --user enable --now skwd-walld.service || exit 1
for i in $(seq 20); do skwd-helm apply "$1" >/dev/null 2>&1 && exit 0; sleep 0.5; done
exit 1', "sh", ThemeService.wallpaper]
        onExited: code => {
            if (code === 0)
                Settings.set("wallpaper.engine", "skwd");
            else
                Quickshell.execDetached(["notify-send", "-a", "Wallpaper", "skwd-wall didn't start", "Kept casquinha's wallpaper. See: journalctl --user -u skwd-walld"]);
            root.switching = false;
        }
    }

    // Gives casquinha's background time to load its image
    Timer {
        id: stopSkwd
        interval: 1500
        onTriggered: {
            Quickshell.execDetached(["systemctl", "--user", "disable", "--now", "skwd-walld.service"]);
            root.switching = false;
        }
    }

    Process {
        running: true
        command: ["sh", "-c", "command -v skwd-helm >/dev/null"]
        onExited: code => root.skwdInstalled = code === 0
    }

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
