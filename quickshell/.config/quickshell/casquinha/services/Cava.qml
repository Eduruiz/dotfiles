pragma Singleton
pragma ComponentBehavior: Bound

// Audio visualizer via cava (extra/cava); only runs while someone requests it
// (`users` > 0), e.g. the open player while playing. Values 0–1 in `bars`.

import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    property int users: 0
    property var bars: []
    readonly property bool running: proc.running

    function acquire() {
        users += 1;
    }
    function release() {
        users = Math.max(0, users - 1);
    }

    Process {
        id: proc
        running: root.users > 0
        command: ["cava", "-p", Quickshell.shellDir + "/assets/cava.conf"]
        stdout: SplitParser {
            onRead: line => {
                const parts = line.split(";");
                const out = [];
                for (let i = 0; i < parts.length; i++) {
                    if (parts[i] !== "")
                        out.push(Number(parts[i]) / 100);
                }
                root.bars = out;
            }
        }
        onRunningChanged: if (!running)
            root.bars = []
    }
}
