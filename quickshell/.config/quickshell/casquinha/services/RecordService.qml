pragma Singleton
pragma ComponentBehavior: Bound

// Screen recording with gpu-screen-recorder (hardware encoding on the GPU).
//
// The screenshot tool's Record mode (Super+Shift+R) picks what to record
// and calls startRegion() / startScreen(); Ctrl+Alt+R records the focused
// screen at once (toggle("screen")). A countdown (record.countdown, 0 = off)
// runs first, then the recording; pause() toggles a pause (SIGUSR2), stop()
// ends it (SIGINT, so the file is finished). After it a notification with a
// thumbnail offers Open / Folder / Copy / Delete (scripts/record-done.sh).
//
// Two profiles, picked per recording (Q in the Record mode): "light"
// (30 fps, medium quality: small files for demos and bug reports) and
// "smooth" (60 fps, very high: things worth watching).
//
// Settings: record.folder (default ~/Videos/Recordings), record.profile
// ("light" | "smooth"), record.<profile>.fps and record.<profile>.quality,
// record.audio (system sound, true), record.mic (false), record.countdown (3).

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland

Singleton {
    id: root

    readonly property bool recording: recorder.running
    // Counting down or recording: the shortcuts stop instead of starting
    readonly property bool busy: recording || countdown > 0
    property bool paused: false
    property int countdown: 0
    property int elapsed: 0 // seconds, pauses left out
    property string file: ""

    // What is recorded: the monitor, and the region in its coordinates
    // (logical pixels; the whole monitor for a screen)
    property string monitor: ""
    property rect region: Qt.rect(0, 0, 0, 0)
    property bool wholeScreen: false

    readonly property string folder: Settings.get("record.folder", "") || (Quickshell.env("HOME") + "/Videos/Recordings")
    readonly property var profiles: ({
            light: {
                label: "Light",
                fps: 30,
                quality: "medium"
            },
            smooth: {
                label: "Smooth",
                fps: 60,
                quality: "very_high"
            }
        })
    readonly property string profile: Settings.get("record.profile", "smooth") === "light" ? "light" : "smooth"
    readonly property int fps: profileFps(profile)
    readonly property string quality: profileQuality(profile)
    readonly property bool audio: Settings.get("record.audio", true)
    readonly property bool mic: Settings.get("record.mic", false)
    readonly property int countdownSeconds: Settings.get("record.countdown", 3)

    readonly property string doneScript: Qt.resolvedUrl("../scripts/record-done.sh").toString().replace("file://", "")

    function profileFps(name: string): int {
        return Settings.get(`record.${name}.fps`, profiles[name].fps);
    }
    function profileQuality(name: string): string {
        return Settings.get(`record.${name}.quality`, profiles[name].quality);
    }
    function setProfile(name: string): void {
        Settings.set("record.profile", name);
    }
    function toggleProfile(): void {
        setProfile(profile === "light" ? "smooth" : "light");
    }

    // Settings shortcuts (the screenshot tool's Record toggles)
    function setAudio(on: bool): void {
        Settings.set("record.audio", on);
    }
    function setMic(on: bool): void {
        Settings.set("record.mic", on);
    }

    // Shortcuts: stop what's going on, or record the focused screen
    function toggle(kind: string): void {
        if (busy) {
            stop();
            return;
        }
        startScreen(Hyprland.focusedMonitor?.name ?? "");
    }

    function startScreen(monitorName: string): void {
        const screen = Quickshell.screens.find(s => s.name === monitorName);
        if (!screen)
            return;
        prepare(monitorName, Qt.rect(0, 0, screen.width, screen.height), true);
    }

    // x/y/width/height in the monitor's logical pixels
    function startRegion(monitorName: string, x: real, y: real, width: real, height: real): void {
        prepare(monitorName, Qt.rect(Math.round(x), Math.round(y), Math.round(width), Math.round(height)), false);
    }

    function prepare(monitorName: string, area: rect, whole: bool): void {
        if (busy)
            return;
        monitor = monitorName;
        region = area;
        wholeScreen = whole;
        if (countdownSeconds > 0) {
            countdown = countdownSeconds;
            countdownTimer.restart();
        } else {
            launch.restart();
        }
    }

    function stop(): void {
        if (countdown > 0) {
            countdown = 0;
            countdownTimer.stop();
            StickerService.clear();
            return;
        }
        // SIGINT lets gpu-screen-recorder finish writing the file; a paused
        // recording is resumed first or the end would be lost
        if (!recorder.running)
            return;
        if (paused)
            recorder.signal(12);
        recorder.signal(2);
    }

    function pause(): void {
        if (!recorder.running)
            return;
        recorder.signal(12); // SIGUSR2: pause / resume
        paused = !paused;
        if (paused)
            pausedAt = Date.now();
        else
            pausedTotal += Date.now() - pausedAt;
    }

    property real startedAt: 0
    property real pausedAt: 0
    property real pausedTotal: 0

    Timer {
        id: countdownTimer
        interval: 1000
        repeat: true
        onTriggered: {
            root.countdown--;
            if (root.countdown <= 0) {
                countdownTimer.stop();
                // The countdown leaves the screen before the first frame
                launch.restart();
            }
        }
    }

    Timer {
        id: launch
        interval: 150
        onTriggered: root.launchRecorder()
    }

    function launchRecorder(): void {
        // Local time (toISOString would be UTC)
        const stamp = Qt.formatDateTime(new Date(), "yyyy-MM-dd_HH-mm-ss");
        root.file = `${root.folder}/Recording_${stamp}.mp4`;
        let capture;
        if (root.wholeScreen) {
            capture = ["-w", root.monitor];
        } else {
            // gpu-screen-recorder takes the region in global layout coordinates
            const screen = Quickshell.screens.find(s => s.name === root.monitor);
            const r = root.region;
            capture = ["-w", "region", "-region", `${r.width}x${r.height}+${r.x + (screen?.x ?? 0)}+${r.y + (screen?.y ?? 0)}`];
        }
        const args = ["gpu-screen-recorder"].concat(capture, ["-f", String(root.fps), "-q", root.quality, "-c", "mp4", "-cursor", "yes", "-o", root.file]);
        const sources = [];
        if (root.audio)
            sources.push("default_output");
        if (root.mic)
            sources.push("default_input");
        if (sources.length)
            args.push("-a", sources.join("|"));
        recorder.command = ["sh", "-c", 'mkdir -p "$1" && shift && exec "$@"', "sh", root.folder].concat(args);
        recorder.running = true;
    }

    Process {
        id: recorder
        onRunningChanged: {
            if (running) {
                root.startedAt = Date.now();
                root.pausedTotal = 0;
                root.paused = false;
                root.elapsed = 0;
            }
        }
        stderr: StdioCollector {
            onStreamFinished: if (text.includes("rror"))
                console.warn("[Record]", text.trim().split("\n").slice(-3).join(" | "))
        }
        onExited: code => {
            root.paused = false;
            StickerService.clear();
            if (root.file !== "")
                Quickshell.execDetached([root.doneScript, root.file]);
        }
    }

    Timer {
        interval: 500
        repeat: true
        running: root.recording && !root.paused
        onTriggered: root.elapsed = Math.floor((Date.now() - root.startedAt - root.pausedTotal) / 1000)
    }

    function formatElapsed(): string {
        const s = root.elapsed;
        const m = Math.floor(s / 60);
        return `${m}:${String(s % 60).padStart(2, "0")}`;
    }
}
