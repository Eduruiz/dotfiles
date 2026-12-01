// Hyprland workspaces (1–10) with icons of the apps open in each.
// Empty = dot | Occupied = up to 3 icons (+N) | Active = highlighted background.
// Click: go to workspace. Scroll: previous/next.

import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Widgets
import qs.services

Row {
    id: root
    property string monitorName: ""
    readonly property int count: 10
    readonly property int maxIcons: 3
    spacing: 4

    readonly property var monitor: Hyprland.monitors.values.find(m => m.name === root.monitorName) ?? null
    readonly property int activeId: monitor?.activeWorkspace?.id ?? -1

    function workspace(id) {
        return Hyprland.workspaces.values.find(w => w.id === id) ?? null;
    }

    // appId (e.g. "kitty", "com.google.Chrome") → icon path, or "" if not found.
    function iconFor(appId) {
        if (!appId)
            return "";
        const entry = DesktopEntries.heuristicLookup(appId);
        const name = entry?.icon || appId;
        return Quickshell.iconPath(name, true);
    }

    Repeater {
        model: root.count

        Rectangle {
            id: ws
            required property int index
            readonly property int wsId: index + 1
            readonly property bool active: wsId === root.activeId
            readonly property var wsObj: root.workspace(wsId)
            readonly property var windows: wsObj?.toplevels?.values ?? []
            readonly property bool occupied: windows.length > 0
            readonly property int iconSize: Theme.iconSize - 2

            anchors.verticalCenter: parent.verticalCenter
            height: Theme.barHeight - 14
            width: occupied ? icons.implicitWidth + 12 : active ? 24 : 12
            radius: height / 2
            color: active ? Theme.primaryContainer : mouse.containsMouse ? Theme.surfaceHigh : "transparent"

            Behavior on width {
                NumberAnimation {
                    duration: 200
                    easing.type: Easing.OutCubic
                }
            }
            Behavior on color {
                ColorAnimation {
                    duration: 200
                }
            }

            // Dot (empty workspace)
            Rectangle {
                visible: !ws.occupied
                anchors.centerIn: parent
                width: ws.active ? 10 : 6
                height: width
                radius: width / 2
                color: ws.active ? Theme.onPrimaryContainer : Theme.outline
            }

            // App icons
            Row {
                id: icons
                visible: ws.occupied
                anchors.centerIn: parent
                spacing: 3

                Repeater {
                    model: ws.windows.slice(0, root.maxIcons)

                    Item {
                        id: win
                        required property var modelData
                        readonly property string appId: modelData?.wayland?.appId ?? modelData?.lastIpcObject?.class ?? ""
                        readonly property string iconPath: root.iconFor(appId)
                        width: ws.iconSize
                        height: ws.iconSize

                        IconImage {
                            anchors.fill: parent
                            visible: win.iconPath !== ""
                            source: win.iconPath
                            implicitSize: ws.iconSize
                        }
                        Icon {
                            anchors.centerIn: parent
                            visible: win.iconPath === ""
                            text: "web_asset"
                            size: ws.iconSize
                            color: ws.active ? Theme.onPrimaryContainer : Theme.textMuted
                        }
                    }
                }

                Text {
                    visible: ws.windows.length > root.maxIcons
                    anchors.verticalCenter: parent.verticalCenter
                    text: "+" + (ws.windows.length - root.maxIcons)
                    color: ws.active ? Theme.onPrimaryContainer : Theme.textMuted
                    font.family: Theme.fontText
                    font.pixelSize: Theme.fontSize - 4
                }
            }

            MouseArea {
                id: mouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                // Hyprland 0.55+ (Lua config): dispatch takes a Lua expression.
                onClicked: Hyprland.dispatch(`hl.dsp.focus({ workspace = ${ws.wsId} })`)
                onWheel: wheel => Hyprland.dispatch(`hl.dsp.focus({ workspace = "${wheel.angleDelta.y > 0 ? "r-1" : "r+1"}" })`)
            }
        }
    }
}
