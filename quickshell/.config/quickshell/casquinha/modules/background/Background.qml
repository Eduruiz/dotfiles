// Desktop wallpaper: one background layer per monitor.
// Path from ThemeService.wallpaper (settings `wallpaper.path`), fitted by
// WallpaperService.fill; a new one cross-fades in.

import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.services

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
            property Image pending: null
            readonly property Image shown: showA ? a : b

            function show(src) {
                if (src === "")
                    return;
                const url = "file://" + src;
                if (!pending && shown.source.toString() === url)
                    return;
                const next = showA ? b : a;
                pending = next;
                if (next.source.toString() === url && next.status === Image.Ready)
                    finish();
                else
                    next.source = url;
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
                    (win.showA ? b : a).source = ""
            }

            Connections {
                target: root
                function onPathChanged() {
                    win.show(root.path);
                }
            }
            Component.onCompleted: show(root.path)

            Image {
                id: a
                anchors.fill: parent
                fillMode: WallpaperService.fillMode(WallpaperService.fill)
                asynchronous: true
                cache: false
                // Keeps the picture while a fit change reloads it
                retainWhileLoading: true
                // "center" shows the image at its own size
                sourceSize: WallpaperService.fill === "center" ? undefined : Qt.size(win.width, win.height)
                // The first one fades in from black too (at login)
                opacity: win.showA ? 1 : 0
                Behavior on opacity {
                    NumberAnimation {
                        duration: 600
                        easing.type: Easing.InOutQuad
                    }
                }
                onStatusChanged: if (status === Image.Ready && win.pending === a)
                    win.finish()
            }
            Image {
                id: b
                anchors.fill: parent
                fillMode: WallpaperService.fillMode(WallpaperService.fill)
                asynchronous: true
                cache: false
                retainWhileLoading: true
                sourceSize: WallpaperService.fill === "center" ? undefined : Qt.size(win.width, win.height)
                opacity: win.showA ? 0 : 1
                Behavior on opacity {
                    NumberAnimation {
                        duration: 600
                        easing.type: Easing.InOutQuad
                    }
                }
                onStatusChanged: if (status === Image.Ready && win.pending === b)
                    win.finish()
            }
        }
    }
}
