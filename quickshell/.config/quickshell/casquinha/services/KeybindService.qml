pragma Singleton
pragma ComponentBehavior: Bound

// Hyprland keybinds that have a description (hypr conf/keybinds.lua), for
// the keybinds panel (Super+/) and the launcher's "?" mode. Read from
// `hyprctl binds -j` when asked, so a new described bind shows up by itself.
// A description "Group: Label" puts the bind in that group. Each one runs
// through casquinha_run_bind (defined in keybinds.lua).

import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    // [{ description, group, label, keys: ["Super", "Shift", "S"], runnable }]
    property var binds: []
    // Group names in the order their first bind appears
    readonly property var groups: {
        const seen = [];
        for (const b of binds)
            if (!seen.includes(b.group))
                seen.push(b.group);
        return seen;
    }

    function refresh(): void {
        proc.running = true;
    }

    // Case-insensitive match on label, group and keys
    function search(text: string): var {
        const words = text.trim().toLowerCase().split(/\s+/).filter(w => w);
        if (!words.length)
            return binds;
        return binds.filter(b => {
            const hay = `${b.label} ${b.group} ${b.keys.join(" ")}`.toLowerCase();
            return words.every(w => hay.includes(w));
        });
    }

    // Runs a bind as if pressed, a moment after the caller closes, so the
    // action meets the window that had focus before the panel
    function run(bind): void {
        if (!bind?.runnable)
            return;
        Quickshell.execDetached(["sh", "-c", 'sleep 0.15; hyprctl eval "casquinha_run_bind($1)" >/dev/null', "sh", JSON.stringify(bind.description)]);
    }

    // Hyprland modmask bits, in the order they are written
    readonly property var modBits: [[64, "Super"], [4, "Ctrl"], [8, "Alt"], [1, "Shift"]]
    readonly property var keyNames: ({
            Period: ".",
            Comma: ",",
            Slash: "/",
            backslash: "\\",
            Equal: "=",
            Minus: "-",
            Semicolon: ";",
            Apostrophe: "'",
            Return: "Enter",
            Escape: "Esc",
            Delete: "Del",
            Page_Up: "PgUp",
            Page_Down: "PgDn",
            Left: "←",
            Right: "→",
            Up: "↑",
            Down: "↓",
            "mouse:272": "Left drag",
            "mouse:273": "Right drag",
            "mouse:274": "Middle click"
        })

    function keysOf(b): var {
        const keys = modBits.filter(m => b.modmask & m[0]).map(m => m[1]);
        // SUPER_L alone (on release) is the Super key itself
        if (!/^SUPER_[LR]$/.test(b.key))
            keys.push(keyNames[b.key] ?? (b.key.length === 1 ? b.key.toUpperCase() : b.key));
        return keys;
    }

    Process {
        id: proc
        command: ["hyprctl", "binds", "-j"]
        stdout: StdioCollector {
            onStreamFinished: {
                let all;
                try {
                    all = JSON.parse(text);
                } catch (e) {
                    console.warn("[Keybinds] bad hyprctl output", e);
                    return;
                }
                const out = [];
                const seen = {};
                for (const b of all) {
                    // Submaps repeat the main ones (scrolloverview); the
                    // universal ones (virtual machine mode) work anywhere
                    if (!b.has_description || (b.submap !== "" && String(b.submap_universal) !== "true") || seen[b.description])
                        continue;
                    seen[b.description] = true;
                    const i = b.description.indexOf(": ");
                    out.push({
                        description: b.description,
                        group: i > 0 ? b.description.slice(0, i) : "Other",
                        label: i > 0 ? b.description.slice(i + 2) : b.description,
                        keys: root.keysOf(b),
                        // Mouse binds (drag to move/resize) only work with the mouse
                        runnable: !b.mouse
                    });
                }
                root.binds = out;
            }
        }
    }
}
