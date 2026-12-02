pragma Singleton
pragma ComponentBehavior: Bound

// Images and GIFs placed on the screen to show up in a recording. They are
// picked in the screenshot tool's Record mode, stay (click-through) while
// recording, and go away when it ends or is cancelled.
// Folder: record.stickersFolder (default ~/Pictures/Stickers).

import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    readonly property string folder: Settings.get("record.stickersFolder", "") || Quickshell.env("HOME") + "/Pictures/Stickers"

    // Image files in the folder
    property var images: []
    // Placed: [{ id, path, screen, x, y, width }] (screen-local, logical px)
    property var placed: []
    property int _nextId: 1

    function refresh(): void {
        lister.running = true;
    }

    function add(path: string, screen: string, centerX: real, centerY: real): void {
        const width = 200;
        placed = placed.concat([
            {
                id: _nextId++,
                path: path,
                screen: screen,
                x: centerX - width / 2,
                y: centerY - width / 2,
                width: width
            }
        ]);
    }

    function update(id: int, changes: var): void {
        placed = placed.map(s => s.id === id ? Object.assign({}, s, changes) : s);
    }

    function remove(id: int): void {
        placed = placed.filter(s => s.id !== id);
    }

    function clear(): void {
        placed = [];
    }

    function onScreen(screen: string): var {
        return placed.filter(s => s.screen === screen);
    }

    // Creates the folder if needed and opens it in the file manager
    function openFolder(): void {
        Quickshell.execDetached(["sh", "-c", 'mkdir -p "$1" && xdg-open "$1"', "sh", root.folder]);
    }

    onFolderChanged: refresh()
    Component.onCompleted: refresh()

    Process {
        id: lister
        command: ["sh", "-c", 'find "$1" -maxdepth 1 -type f -exec file --mime-type -0 {} + 2>/dev/null | tr "\\0" "\\t" | awk -F "\\t" "\\$2 ~ /image\\// { print \\$1 }" | sort', "sh", root.folder]
        stdout: StdioCollector {
            onStreamFinished: root.images = text.split("\n").filter(l => l !== "")
        }
    }
}
