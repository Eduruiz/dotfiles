// Desktop wallpaper: one background layer per monitor.
// Path from ThemeService.wallpaper (settings `wallpaper.path`); a new one
// cross-fades in.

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

            // Two images: the new one fades in over the old one.
            property bool showA: true

            function show(src) {
                if (src === "" || src === (showA ? a.source.toString() : b.source.toString()).replace("file://", ""))
                    return;
                const next = showA ? b : a;
                next.source = "file://" + src;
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
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                cache: false
                sourceSize.width: win.width
                sourceSize.height: win.height
                Behavior on opacity {
                    NumberAnimation {
                        duration: 600
                        easing.type: Easing.InOutQuad
                    }
                }
                // Waits for the image so the first one fades in too (from black, at login)
                opacity: win.showA && status === Image.Ready ? 1 : 0
                onStatusChanged: if (status === Image.Ready && !win.showA)
                    win.showA = true
            }
            Image {
                id: b
                anchors.fill: parent
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                cache: false
                sourceSize.width: win.width
                sourceSize.height: win.height
                Behavior on opacity {
                    NumberAnimation {
                        duration: 600
                        easing.type: Easing.InOutQuad
                    }
                }
                opacity: !win.showA && status === Image.Ready ? 1 : 0
                onStatusChanged: if (status === Image.Ready && win.showA)
                    win.showA = false
            }
        }
    }
}
