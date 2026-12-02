pragma Singleton
pragma ComponentBehavior: Bound

// Screen recording with gpu-screen-recorder (hardware encoding on the GPU).
// toggle(kind, audio): kind "region" (pick with slurp) or "screen" (focused
// monitor); calling any toggle while recording stops it. On stop, a
// notification offers to open the video or its folder.
// Settings: record.folder (default ~/Videos/Recordings), record.fps (60),
// record.quality ("very_high").

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland

Singleton {
    id: root

    readonly property bool recording: recorder.running
    property real startedAt: 0
    property int elapsed: 0 // seconds
    property string file: ""
    property bool withAudio: false

    readonly property string folder: Settings.get("record.folder", "") || (Quickshell.env("HOME") + "/Videos/Recordings")
    readonly property int fps: Settings.get("record.fps", 60)
    readonly property string quality: Settings.get("record.quality", "very_high")

    function toggle(kind: string, audio: bool): void {
        if (root.recording) {
            stop();
            return;
        }
        root.withAudio = audio;
        if (kind === "region")
            pickRegion.running = true;
        else
            start(["-w", Hyprland.focusedMonitor?.name ?? "screen"]);
    }

    function stop(): void {
        // SIGINT lets gpu-screen-recorder finish writing the file.
        if (recorder.running)
            recorder.signal(2);
    }

    function start(capture): void {
        // Local time (toISOString would be UTC).
        const stamp = Qt.formatDateTime(new Date(), "yyyy-MM-dd_HH-mm-ss");
        root.file = `${root.folder}/Recording_${stamp}.mp4`;
        const args = ["gpu-screen-recorder"].concat(capture, ["-f", String(root.fps), "-q", root.quality, "-c", "mp4", "-cursor", "yes", "-o", root.file]);
        if (root.withAudio)
            args.push("-a", "default_output");
        recorder.command = ["sh", "-c", 'mkdir -p "$1" && shift && exec "$@"', "sh", root.folder].concat(args);
        recorder.running = true;
    }

    // Region picker: slurp prints WxH+X+Y; Esc cancels (empty output).
    Process {
        id: pickRegion
        // stdin from /dev/null: with a non-tty stdin slurp waits to read
        // predefined boxes from it and never shows the selection.
        command: ["sh", "-c", "exec slurp -f '%wx%h+%x+%y' < /dev/null"]
        stdout: StdioCollector {
            onStreamFinished: {
                const region = text.trim();
                if (/^\d+x\d+\+-?\d+\+-?\d+$/.test(region))
                    root.start(["-w", "region", "-region", region]);
            }
        }
    }

    Process {
        id: recorder
        onRunningChanged: {
            if (running) {
                root.startedAt = Date.now();
                root.elapsed = 0;
            }
        }
        stderr: StdioCollector {
            onStreamFinished: if (text.includes("rror"))
                console.warn("[Record]", text.trim().split("\n").slice(-3).join(" | "))
        }
        onExited: code => {
            if (root.file !== "")
                done.running = true;
        }
    }

    // "Recording saved" notification with Open / Show in folder actions.
    Process {
        id: done
        command: ["sh", "-c", '[ -s "$1" ] || exit 0; a=$(notify-send -a "Screen recording" -i media-record "Recording saved" "$(basename "$1")" -A open=Open -A folder="Show in folder" --wait); case "$a" in open) xdg-open "$1" ;; folder) xdg-open "$(dirname "$1")" ;; esac', "sh", root.file]
    }

    Timer {
        interval: 1000
        repeat: true
        running: root.recording
        onTriggered: root.elapsed = Math.floor((Date.now() - root.startedAt) / 1000)
    }

    function formatElapsed(): string {
        const s = root.elapsed;
        const m = Math.floor(s / 60);
        return `${m}:${String(s % 60).padStart(2, "0")}`;
    }
}
