// Desktop wallpaper: one background layer per monitor.
// Path from ThemeService.wallpaper (settings `wallpaper.path`), fitted by
// WallpaperService.fill; a new one cross-fades in.
//
// A video pauses where it can't be seen: on a monitor whose workspace has a
// fullscreen (or maximized) window, and everywhere while the session is
// locked (the lock screen plays its own).

import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import qs.services
import qs.components

Scope {
    id: root

    // Single source of truth for the wallpaper path.
    readonly property string path: ThemeService.wallpaper

    Variants {
        model: Quickshell.screens

        PanelWindow {
            id: win
            required property var modelData
            screen: modelData

            anchors {
                top: true
                bottom: true
                left: true
                right: true
            }
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Background
            WlrLayershell.namespace: "casquinha-background"
            color: "black"

            // Two images: the new one loads in the hidden slot, then fades in
            // over the old one; the old slot is emptied after the fade, so a
            // reload (fit change) never brings back the previous wallpaper.
            property bool showA: false
            property WallpaperView pending: null
            readonly property WallpaperView shown: showA ? a : b

            // A fullscreen workspace covers the video once it has slid in
            // (Hyprland's workspaces animation, 700 ms): pausing waits for
            // that, playing again doesn't
            readonly property bool fullscreen: Hyprland.monitorFor(win.modelData)?.activeWorkspace?.hasFullscreen ?? false
            property bool covered: false
            onFullscreenChanged: {
                if (fullscreen) {
                    coverDelay.restart();
                } else {
                    coverDelay.stop();
                    covered = false;
                }
            }
            Timer {
                id: coverDelay
                interval: 800
                onTriggered: win.covered = win.fullscreen
            }
            // Back to playing as the password is accepted, so it has caught up
            // by the time the lock goes away
            readonly property bool playing: !covered && (!LockService.locked || LockService.status === "done")
            // Catching up with the lock screen's video happens under the lock
            readonly property bool catchUp: LockService.locked

            function show(src) {
                if (src === "")
                    return;
                if (!pending && shown.path === src)
                    return;
                const next = showA ? b : a;
                pending = next;
                if (next.path === src && next.ready)
                    finish();
                else
                    next.path = src;
            }

            function finish() {
                showA = pending === a;
                pending = null;
                clearOld.restart();
            }

            Timer {
                id: clearOld
                interval: 700
                onTriggered: if (!win.pending)
                    (win.showA ? b : a).path = ""
            }

            Connections {
                target: root
                function onPathChanged() {
                    win.show(root.path);
                }
            }
            Component.onCompleted: show(root.path)

            WallpaperView {
                id: a
                anchors.fill: parent
                // The incoming one starts during the fade, the outgoing one stops
                playing: win.playing && (win.showA || win.pending === a)
                catchUp: win.catchUp
                // The first one fades in from black too (at login)
                opacity: win.showA ? 1 : 0
                Behavior on opacity {
                    NumberAnimation {
                        duration: 600
                        easing.type: Easing.InOutQuad
                    }
                }
                onReadyChanged: if (ready && win.pending === a)
                    win.finish()
            }
            WallpaperView {
                id: b
                anchors.fill: parent
                playing: win.playing && (!win.showA || win.pending === b)
                catchUp: win.catchUp
                opacity: win.showA ? 0 : 1
                Behavior on opacity {
                    NumberAnimation {
                        duration: 600
                        easing.type: Easing.InOutQuad
                    }
                }
                onReadyChanged: if (ready && win.pending === b)
                    win.finish()
            }
        }
    }
}
