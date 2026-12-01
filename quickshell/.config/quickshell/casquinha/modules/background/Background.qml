// Desktop wallpaper: one background layer per monitor.
// Source: settings `wallpaper.path`, else the path matugen's wallpaper template
// writes (~/.local/state/quickshell/user/generated/wallpaper/path.txt, the same
// file that drives the theme), watched so a new wallpaper cross-fades in.

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs.services

Scope {
    id: root

    readonly property string statePath: Quickshell.env("HOME") + "/.local/state/quickshell/user/generated/wallpaper/path.txt"
    property string generatedPath: ""
    readonly property string path: Settings.get("wallpaper.path", "") || generatedPath

    FileView {
        path: root.statePath
        watchChanges: true
        onFileChanged: reload()
        onLoaded: root.generatedPath = text().trim()
    }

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
            color: Theme.background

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
                opacity: win.showA ? 1 : 0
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
                opacity: win.showA ? 0 : 1
                onStatusChanged: if (status === Image.Ready && win.showA)
                    win.showA = false
            }
        }
    }
}
