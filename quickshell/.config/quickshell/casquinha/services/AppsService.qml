pragma Singleton
pragma ComponentBehavior: Bound

// Installed applications: category grouping and search.
// Categories come from the freedesktop `Categories=` key of .desktop files.

import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    // Tabs shown in the launcher, in order. `match` lists freedesktop main categories.
    readonly property var categories: [
        {
            id: "all",
            label: "All",
            icon: "apps",
            match: []
        },
        {
            id: "media",
            label: "Media",
            icon: "play_circle",
            match: ["AudioVideo", "Audio", "Video"]
        },
        {
            id: "internet",
            label: "Internet",
            icon: "language",
            match: ["Network"]
        },
        {
            id: "dev",
            label: "Development",
            icon: "code",
            match: ["Development"]
        },
        {
            id: "games",
            label: "Games",
            icon: "sports_esports",
            match: ["Game"]
        },
        {
            id: "graphics",
            label: "Graphics",
            icon: "palette",
            match: ["Graphics"]
        },
        {
            id: "office",
            label: "Office",
            icon: "description",
            match: ["Office", "Education", "Science"]
        },
        {
            id: "system",
            label: "System",
            icon: "settings",
            match: ["System", "Settings"]
        },
        {
            id: "utilities",
            label: "Utilities",
            icon: "build",
            match: ["Utility"]
        },
        {
            id: "other",
            label: "Other",
            icon: "more_horiz",
            match: null
        }
    ]

    // Visible apps, sorted by name.
    // Visible apps, sorted by name. This is a debounced snapshot, NOT a live
    // binding: Quickshell can rescan DesktopEntries repeatedly (e.g. after a
    // lookup for an unknown app id), and binding straight to it re-ran every
    // dependent (launcher, bar icons) on each frame, which made opening slow.
    property var apps: []
    // Bumped whenever the snapshot changes (icon cache is invalidated with it).
    property int revision: 0

    function toList(v) {
        if (v === undefined || v === null)
            return [];
        if (typeof v === "string")
            return v.split(";").filter(x => x);
        return Array.from(v);
    }

    // Snapshot as plain JS data. DesktopEntry objects are destroyed and recreated
    // when Quickshell rescans, so holding references to them crashes delegates.
    function refreshApps() {
        const list = DesktopEntries.applications.values.filter(e => !e.noDisplay).map(e => ({
                    id: e.id,
                    name: e.name ?? "",
                    genericName: e.genericName ?? "",
                    comment: e.comment ?? "",
                    icon: e.icon ?? "",
                    keywords: root.toList(e.keywords).join(" "),
                    categories: root.toList(e.categories)
                })).sort((a, b) => a.name.localeCompare(b.name));
        // Only publish real changes: identical rescans must not ripple through
        // the UI (that is what fed the re-evaluation loop).
        const sig = list.map(a => a.id + "|" + a.name + "|" + a.icon).join("\n");
        if (sig === root._signature)
            return;
        const firstLoad = root._signature === "";
        root._signature = sig;
        root.apps = list;
        root.iconCache = {};
        root.revision += 1;
        if (!firstLoad)
            root.reloadIconTheme();
    }
    property string _signature: ""

    // Qt keeps icon lookups for the life of the process, misses included: an
    // app installed with casquinha running kept a broken icon until a
    // restart. qt6ct (QT_QPA_PLATFORMTHEME) reloads its settings ~3s after
    // something changes in its config dir, and that makes Qt drop the cache;
    // a file created and removed there sets it off. Then the icons are looked
    // up again (revision).
    function reloadIconTheme() {
        Quickshell.execDetached(["sh", "-c", 'f="${XDG_CONFIG_HOME:-$HOME/.config}/qt6ct/.casquinha-icons"; : > "$f"; rm -f "$f"']);
        iconReloadTimer.restart();
    }

    Timer {
        id: iconReloadTimer
        interval: 4500
        onTriggered: {
            root.iconCache = {};
            root.revision += 1;
        }
    }

    Timer {
        id: refreshTimer
        interval: 300
        onTriggered: root.refreshApps()
    }

    Connections {
        target: DesktopEntries.applications
        function onValuesChanged() {
            refreshTimer.restart();
        }
    }

    Component.onCompleted: refreshTimer.restart()

    // appId (e.g. "kitty", "com.google.Chrome") → icon path, or "" if unknown.
    // Cached and computed imperatively so bar bindings never depend on DesktopEntries.
    property var iconCache: ({})

    function iconForAppId(appId) {
        if (!appId)
            return "";
        if (appId in root.iconCache)
            return root.iconCache[appId];
        const entry = DesktopEntries.heuristicLookup(appId);
        const name = entry?.icon || appId;
        const path = name.startsWith("/") ? "file://" + name : Quickshell.iconPath(name, true);
        root.iconCache[appId] = path;
        return path;
    }

    function categoryList(entry) {
        return entry.categories ?? [];
    }

    function inCategory(entry, cat) {
        if (cat.id === "all")
            return true;
        const cats = categoryList(entry);
        if (cat.match === null) {
            // "Other": none of the known categories.
            const known = root.categories.filter(c => c.match && c.match.length).reduce((acc, c) => acc.concat(c.match), []);
            return !cats.some(x => known.includes(x));
        }
        return cats.some(x => cat.match.includes(x));
    }

    // Score how well `entry` matches `query` (higher is better, 0 = no match).
    function score(entry, query) {
        const q = query.toLowerCase();
        const name = (entry.name ?? "").toLowerCase();
        if (name === q)
            return 1000;
        if (name.startsWith(q))
            return 800;
        if (name.split(/[\s\-_.]+/).some(w => w.startsWith(q)))
            return 600;
        if (name.includes(q))
            return 400;
        const extra = [entry.genericName, entry.keywords, entry.comment, entry.id].join(" ").toLowerCase();
        if (extra.includes(q))
            return 200;
        // Subsequence match on the name ("gch" → "Google CHrome").
        let i = 0;
        for (const ch of name) {
            if (ch === q[i])
                i++;
            if (i === q.length)
                return 100;
        }
        return 0;
    }

    // Apps for a category, optionally filtered and ranked by a search query.
    function query(categoryId, text) {
        const cat = root.categories.find(c => c.id === categoryId) ?? root.categories[0];
        const list = root.apps.filter(e => inCategory(e, cat));
        const q = (text ?? "").trim();
        if (q === "")
            return list;
        return list.map(e => ({
                    e,
                    s: score(e, q)
                })).filter(x => x.s > 0).sort((a, b) => b.s - a.s || a.e.name.localeCompare(b.e.name)).map(x => x.e);
    }

    function count(categoryId) {
        const cat = root.categories.find(c => c.id === categoryId);
        return cat ? root.apps.filter(e => inCategory(e, cat)).length : 0;
    }

    function iconFor(entry) {
        root.revision; // looked up again when the icon theme reloads
        const icon = entry?.icon ?? "";
        // Absolute paths are used as-is (iconPath's fallback suffix breaks them).
        if (icon.startsWith("/"))
            return "file://" + icon;
        const path = icon !== "" ? Quickshell.iconPath(icon, true) : "";
        return path !== "" ? path : Quickshell.iconPath("application-x-executable", true);
    }

    // ---- Usage history (frecency) ----
    // { "<desktop id>": { count, last } } persisted in the shell state dir.
    property var usage: ({})

    FileView {
        id: usageFile
        path: Quickshell.statePath("app-usage.json")
        onLoaded: {
            try {
                root.usage = JSON.parse(text());
            } catch (e) {
                root.usage = {};
            }
        }
    }

    function recordLaunch(entry) {
        const u = Object.assign({}, root.usage);
        const prev = u[entry.id] ?? {
            count: 0,
            last: 0
        };
        u[entry.id] = {
            count: prev.count + 1,
            last: Date.now()
        };
        root.usage = u;
        usageFile.setText(JSON.stringify(u));
    }

    // Launch count weighted by how recently the app was used.
    function frecency(entry) {
        const r = root.usage[entry.id];
        if (!r)
            return 0;
        const days = (Date.now() - r.last) / 86400000;
        const weight = days < 1 ? 1 : days < 7 ? 0.7 : days < 30 ? 0.4 : 0.2;
        return r.count * weight;
    }

    // Quick launcher: empty query = most used apps; otherwise search ranked
    // by match quality with frecency as a boost.
    function quickQuery(text, limit) {
        const q = (text ?? "").trim();
        if (q === "")
            return root.apps.filter(e => frecency(e) > 0).sort((a, b) => frecency(b) - frecency(a)).slice(0, limit);
        return root.apps.map(e => ({
                    e,
                    s: score(e, q)
                })).filter(x => x.s > 0).map(x => ({
                    e: x.e,
                    s: x.s + Math.min(frecency(x.e) * 15, 150)
                })).sort((a, b) => b.s - a.s || a.e.name.localeCompare(b.e.name)).slice(0, limit).map(x => x.e);
    }

    function launch(entry) {
        const live = DesktopEntries.byId(entry.id);
        if (!live)
            return;
        recordLaunch(entry);
        live.execute();
    }
}
