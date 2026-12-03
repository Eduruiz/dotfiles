// Bar indicator while the screen or a window is being shared: what is
// shared and, during a screen share, that notification popups are hidden.

import QtQuick
import qs.services

Item {
    id: root
    implicitWidth: row.implicitWidth
    implicitHeight: row.implicitHeight

    readonly property bool screen: ScreenShareService.monitors.length > 0

    Row {
        id: row
        spacing: 8

        Icon {
            anchors.verticalCenter: parent.verticalCenter
            text: "screen_share"
            filled: true
            size: Theme.iconSize
            color: Theme.primary
        }

        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: root.screen ? "Sharing screen" : "Sharing window"
            color: Theme.text
            font.family: Theme.fontText
            font.pixelSize: Theme.fontSize - 1
        }

        // Popups show only the app while the screen is shared
        Icon {
            anchors.verticalCenter: parent.verticalCenter
            visible: root.screen && ScreenShareService.privatePopups
            text: "notifications_off"
            size: Theme.iconSize - 4
            color: Theme.textMuted
        }
    }
}
