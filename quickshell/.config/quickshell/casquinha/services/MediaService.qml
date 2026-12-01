pragma Singleton
pragma ComponentBehavior: Bound

// "Current" MPRIS player, shared by the bar island and the popup.
// Rule: user's choice > the one playing > the first one.

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Mpris
import Quickshell.Services.Pipewire

Singleton {
    id: root

    // playerctld is a proxy that duplicates the real player: ignore it.
    readonly property var players: Mpris.players.values.filter(p => !(p.dbusName ?? "").includes("playerctld"))
    property var selected: null

    readonly property var player: {
        if (selected && players.includes(selected))
            return selected;
        return players.find(p => p.isPlaying) ?? players[0] ?? null;
    }

    // Cover art. Flatpak apps (e.g. Chrome) save the art in the sandbox's private /tmp,
    // which on the host lives at $XDG_RUNTIME_DIR/.flatpak/<app-id>/tmp. Since not every
    // player reports its app-id (Chrome doesn't), search for the file in those /tmp dirs.
    readonly property string rawArtUrl: player?.trackArtUrl ?? ""
    property string artUrl: ""

    onRawArtUrlChanged: {
        if (!rawArtUrl.startsWith("file:///tmp/")) {
            artUrl = rawArtUrl;
            return;
        }
        // File name only, no slashes (it comes from player metadata: untrusted).
        const name = rawArtUrl.slice(12);
        if (name.includes("/") || name === "") {
            artUrl = "";
            return;
        }
        artResolver.command = ["sh", "-c", 'f="/tmp/$1"; [ -e "$f" ] && { echo "$f"; exit; }; for d in "$XDG_RUNTIME_DIR"/.flatpak/*/tmp; do [ -e "$d/$1" ] && { echo "$d/$1"; exit; }; done', "sh", name];
        artResolver.running = true;
    }

    Process {
        id: artResolver
        stdout: StdioCollector {
            onStreamFinished: {
                const path = text.trim();
                root.artUrl = path !== "" ? "file://" + path : "";
            }
        }
    }

    readonly property bool hasTrack: player !== null && (player.trackTitle ?? "") !== ""

    // Monitor where the player popup is open ("" = closed).
    property string popupOn: ""

    function togglePopup(monitorName) {
        popupOn = popupOn === monitorName ? "" : monitorName;
    }

    // ---- Player volume ----
    // Many players (e.g. Chrome) advertise MPRIS volume but ignore it.
    // Prefer the app's PipeWire stream volume (same as the system mixer);
    // MPRIS is the fallback. The stream only exists while the app outputs sound.
    // Quickshell only fills `properties`/`audio` for tracked nodes: track
    // all streams. (Note: for streams, `isSink` doesn't mean input/output;
    // filter by media.class instead.)
    readonly property var streams: Pipewire.nodes.values.filter(n => n.isStream)
    PwObjectTracker {
        objects: root.streams
    }

    readonly property var stream: {
        const p = player;
        if (!p)
            return null;
        const keys = [p.identity, p.desktopEntry, (p.dbusName ?? "").split(".")[3]].filter(k => k).map(k => k.toLowerCase());
        return streams.find(n => {
            const props = n.properties ?? {};
            if (props["media.class"] !== "Stream/Output/Audio" || !n.audio)
                return false;
            const hay = [n.name, props["application.name"], props["application.process.binary"], props["pipewire.access.portal.app_id"], props["application.id"]].filter(v => v).join(" ").toLowerCase();
            return keys.some(k => hay.includes(k));
        }) ?? null;
    }

    readonly property bool volumeAvailable: stream !== null || (player?.volumeSupported ?? false)
    readonly property real volume: stream?.audio?.volume ?? player?.volume ?? 0

    function setVolume(v) {
        v = Math.max(0, Math.min(1, v));
        if (stream?.audio)
            stream.audio.volume = v;
        else if (player?.volumeSupported)
            player.volume = v;
    }

    function select(p) {
        selected = p;
    }

    // MPRIS doesn't emit position changes by itself: force updates while playing.
    Timer {
        interval: 1000
        repeat: true
        running: root.player?.isPlaying ?? false
        onTriggered: root.player.positionChanged()
    }

    function formatTime(seconds) {
        if (!isFinite(seconds) || seconds < 0)
            return "0:00";
        const s = Math.floor(seconds);
        const h = Math.floor(s / 3600);
        const m = Math.floor((s % 3600) / 60);
        const ss = String(s % 60).padStart(2, "0");
        return h > 0 ? `${h}:${String(m).padStart(2, "0")}:${ss}` : `${m}:${ss}`;
    }
}
