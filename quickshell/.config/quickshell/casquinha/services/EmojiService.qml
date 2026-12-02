pragma Singleton
pragma ComponentBehavior: Bound

// Emoji list from the Unicode data file (extra/unicode-emoji), for the
// launcher's "." mode. Skin-tone variants are left out; recently used emojis
// come first on an empty query.

import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    // [{ emoji, name, group }]
    property var all: []
    property var usage: ({})

    FileView {
        path: "/usr/share/unicode/emoji/emoji-test.txt"
        onLoaded: {
            const out = [];
            let group = "";
            for (const line of text().split("\n")) {
                if (line.startsWith("# group:")) {
                    group = line.slice(8).trim();
                    continue;
                }
                // "1F600 ; fully-qualified # 😀 E1.0 grinning face"
                const m = line.match(/;\s*fully-qualified\s*#\s*(\S+)\s+E\d+\.\d+\s+(.+)$/);
                if (!m || m[2].includes("skin tone"))
                    continue;
                out.push({
                    emoji: m[1],
                    name: m[2],
                    group
                });
            }
            root.all = out;
        }
    }

    FileView {
        id: usageFile
        path: Quickshell.statePath("emoji-usage.json")
        onLoaded: {
            try {
                root.usage = JSON.parse(text());
            } catch (e) {}
        }
    }

    function search(query: string, limit: int): var {
        const q = query.trim().toLowerCase();
        if (q === "") {
            const used = root.all.filter(e => root.usage[e.emoji]).sort((a, b) => root.usage[b.emoji] - root.usage[a.emoji]);
            return used.concat(root.all.filter(e => !root.usage[e.emoji])).slice(0, limit);
        }
        const words = q.split(/\s+/);
        return root.all.filter(e => words.every(w => e.name.includes(w) || e.group.toLowerCase().includes(w))).sort((a, b) => (a.name.startsWith(q) ? 0 : 1) - (b.name.startsWith(q) ? 0 : 1) || (root.usage[b.emoji] ?? 0) - (root.usage[a.emoji] ?? 0)).slice(0, limit);
    }

    function copy(item): void {
        Quickshell.execDetached(["wl-copy", "--", item.emoji]);
        const u = Object.assign({}, root.usage);
        u[item.emoji] = (u[item.emoji] ?? 0) + 1;
        root.usage = u;
        usageFile.setText(JSON.stringify(u));
    }
}
