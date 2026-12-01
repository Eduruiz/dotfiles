// System tray (StatusNotifierItem): Dropbox, Discord, etc.
// Left click: activate. Right click: app menu.

import QtQuick
import Quickshell
import Quickshell.Services.SystemTray
import Quickshell.Widgets
import qs.services

Row {
    id: root
    spacing: 8
    readonly property bool hasItems: trayRepeater.count > 0

    // Bar window (needed to anchor the menu).
    property var barWindow

    Repeater {
        id: trayRepeater
        model: SystemTray.items

        IconImage {
            id: item
            required property SystemTrayItem modelData
            anchors.verticalCenter: parent.verticalCenter
            implicitSize: Theme.iconSize

            // A named icon (image://icon/<name>) missing from the icon theme
            // renders as a magenta checkerboard: use a Material Symbol instead.
            readonly property string themeIconName: modelData.icon.startsWith("image://icon/") ? modelData.icon.slice(13).split("?")[0] : ""
            readonly property bool missing: themeIconName !== "" && Quickshell.iconPath(themeIconName, true) === ""
            source: missing ? "" : modelData.icon

            Icon {
                anchors.centerIn: parent
                visible: item.missing
                text: item.themeIconName.includes("keyboard") ? "keyboard" : "apps"
                size: Theme.iconSize
            }

            QsMenuAnchor {
                id: menu
                menu: item.modelData.menu
                anchor.window: root.barWindow
                anchor.item: item
                anchor.edges: Edges.Bottom
                anchor.gravity: Edges.Bottom
            }

            MouseArea {
                anchors.fill: parent
                acceptedButtons: Qt.LeftButton | Qt.RightButton
                cursorShape: Qt.PointingHandCursor
                onClicked: mouse => {
                    const it = item.modelData;
                    if (mouse.button === Qt.LeftButton && !it.onlyMenu)
                        it.activate();
                    else if (it.hasMenu)
                        menu.open();
                }
            }
        }
    }
}
