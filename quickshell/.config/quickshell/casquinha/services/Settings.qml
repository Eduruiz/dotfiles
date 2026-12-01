pragma Singleton
pragma ComponentBehavior: Bound

// User preferences, persisted as JSON in ~/.config/casquinha/settings.json.
// Read with get("osd.style", "attached"); write with set("osd.style", "pill").
// The file is watched: editing it by hand (or from a future preferences panel)
// applies immediately. Missing keys fall back to the defaults given to get().

import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    readonly property string path: (Quickshell.env("XDG_CONFIG_HOME") || Quickshell.env("HOME") + "/.config") + "/casquinha/settings.json"

    // Parsed file contents (nested objects).
    property var data: ({})
    property bool loaded: false

    function get(key: string, fallback: var): var {
        let node = root.data;
        for (const part of key.split(".")) {
            if (node === null || typeof node !== "object" || !(part in node))
                return fallback;
            node = node[part];
        }
        return node;
    }

    function set(key: string, value: var): void {
        // Copy so bindings on `data` re-evaluate.
        const copy = JSON.parse(JSON.stringify(root.data));
        const parts = key.split(".");
        let node = copy;
        for (let i = 0; i < parts.length - 1; i++) {
            if (typeof node[parts[i]] !== "object" || node[parts[i]] === null)
                node[parts[i]] = {};
            node = node[parts[i]];
        }
        node[parts[parts.length - 1]] = value;
        root.data = copy;
        file.setText(JSON.stringify(copy, null, 2) + "\n");
    }

    // The directory must exist before the first write.
    Process {
        running: true
        command: ["mkdir", "-p", root.path.substring(0, root.path.lastIndexOf("/"))]
    }

    FileView {
        id: file
        path: root.path
        watchChanges: true
        onFileChanged: reload()
        onLoaded: {
            try {
                root.data = JSON.parse(text());
            } catch (e) {
                console.warn("[Settings] invalid JSON in", root.path, e);
            }
            root.loaded = true;
        }
        // First run: no file yet, so nothing is being watched. Create it and
        // re-arm the watcher so later edits (by hand or by a panel) apply.
        onLoadFailed: {
            root.loaded = true;
            file.setText("{}\n");
            rearm.start();
        }
    }

    Timer {
        id: rearm
        interval: 200
        onTriggered: {
            file.watchChanges = false;
            file.watchChanges = true;
            file.reload();
        }
    }
}
