pragma Singleton
pragma ComponentBehavior: Bound

// What is being shared (Hyprland's screencastv2 event: "1,monitor,DP-1",
// "1,window,<title>", "0,…" when it ends).
//
// While a whole monitor is captured, notification popups on it show only
// the app (share.privatePopups, default on); a shared window doesn't
// capture the popups, so nothing changes then. The bar shows a pill while
// something is shared; when a monitor share ends, a notification says how
// many arrived meanwhile (they're all in the history).
//
// Chrome opens and closes short captures for its picker's previews: the
// pill waits `settle` ms before it shows, the private popups don't wait.
// A shared window also ends and restarts its capture every second or so
// at times: an end only counts after `grace` ms without a restart.

import QtQuick
import Quickshell
import Quickshell.Hyprland

Singleton {
    id: root

    // "monitor:DP-1" / "window:<title>" → captures open on it
    property var sessions: ({})

    readonly property var keys: Object.keys(sessions)
    // Monitors whose whole picture is captured
    readonly property var monitors: keys.filter(k => k.startsWith("monitor:")).map(k => k.slice(8))
    readonly property var windows: keys.filter(k => k.startsWith("window:")).map(k => k.slice(7))
    readonly property bool capturing: keys.length > 0

    // Ends not applied yet (key → count), dropped by a restart in time
    property var ending: ({})
    readonly property int grace: 3000

    // Capturing for longer than `settle`: what the bar shows
    property bool sharing: false
    readonly property int settle: 1500

    readonly property bool privatePopups: Settings.get("share.privatePopups", true)

    // Notifications that arrived while a monitor was shared
    property int missed: 0

    function monitorShared(name: string): bool {
        return monitors.includes(name);
    }

    // Popups on this monitor hide their content
    function isPrivate(monitorName: string): bool {
        return privatePopups && monitorShared(monitorName);
    }

    // NotificationService calls this for each new notification
    function noteNotification(): void {
        if (monitors.length > 0)
            missed++;
    }

    Connections {
        target: Hyprland
        function onRawEvent(event) {
            if (event.name !== "screencastv2")
                return;
            // The title may hold commas: split the first two only
            const data = event.data;
            const a = data.indexOf(",");
            const b = data.indexOf(",", a + 1);
            if (a < 0 || b < 0)
                return;
            root.update(data.slice(0, a) === "1", `${data.slice(a + 1, b)}:${data.slice(b + 1)}`);
        }
    }

    function update(on: bool, key: string): void {
        const e = Object.assign({}, ending);
        if (on) {
            // A restart of a capture that just ended: it never stopped
            if ((e[key] ?? 0) > 0) {
                e[key]--;
                ending = e;
                return;
            }
            const s = Object.assign({}, sessions);
            s[key] = (s[key] ?? 0) + 1;
            sessions = s;
            if (!sharing)
                settleTimer.restart();
        } else if (sessions[key] !== undefined) {
            e[key] = (e[key] ?? 0) + 1;
            ending = e;
            endTimer.restart();
        }
    }

    // The ends that weren't restarted within `grace`
    function applyEnds(): void {
        const s = Object.assign({}, sessions);
        for (const key in ending) {
            if (s[key] === undefined)
                continue;
            s[key] -= ending[key];
            if (s[key] <= 0)
                delete s[key];
        }
        ending = {};
        const hadMonitor = monitors.length > 0;
        // Read before `sessions` changes: the end of the capture clears it
        const wasSharing = sharing;
        sessions = s;
        if (hadMonitor && monitors.length === 0)
            monitorShareEnded(wasSharing);
    }

    function monitorShareEnded(wasSharing: bool): void {
        // Only after a real share (not a picker preview)
        if (wasSharing && missed > 0)
            Quickshell.execDetached(["notify-send", "-a", "casquinha", "Screen share ended", missed === 1 ? "1 notification arrived while sharing" : `${missed} notifications arrived while sharing`]);
        missed = 0;
    }

    onCapturingChanged: {
        if (!capturing) {
            settleTimer.stop();
            sharing = false;
        }
    }

    // Some capture that hasn't ended (a preview that ended is still in
    // `sessions` during the grace)
    function live(): bool {
        return keys.some(k => sessions[k] > (ending[k] ?? 0));
    }

    Timer {
        id: endTimer
        interval: root.grace
        onTriggered: root.applyEnds()
    }

    Timer {
        id: settleTimer
        interval: root.settle
        onTriggered: root.sharing = root.live()
    }
}
