// Bar bell: opens the notification history; badge counts conversations not
// seen yet (logic from lyne-dots' NotificationButton, GPL-3.0).

import QtQuick
import Quickshell
import qs.services
import qs.components

Item {
    id: root

    property var barWindow
    readonly property string screenName: barWindow?.screen?.name ?? ""
    readonly property int unseen: NotificationService.unseenCount
    readonly property bool active: NotificationService.historyScreen !== "" && NotificationService.historyScreen === screenName

    implicitWidth: Theme.iconSize + 4
    implicitHeight: Theme.iconSize + 4

    Icon {
        id: bell
        anchors.centerIn: parent
        text: NotificationService.dndEnabled ? "notifications_off" : root.unseen > 0 ? "notifications_unread" : "notifications"
        filled: root.active
        color: root.active ? Theme.primary : NotificationService.dndEnabled ? Theme.textMuted : Theme.text
    }

    // Badge on the bell's top-right corner (dimmer under do not disturb).
    Rectangle {
        visible: root.unseen > 0
        anchors.horizontalCenter: bell.right
        anchors.verticalCenter: bell.top
        anchors.horizontalCenterOffset: -3
        anchors.verticalCenterOffset: 4
        height: 14
        width: Math.max(height, badgeText.implicitWidth + 6)
        radius: height / 2
        color: NotificationService.dndEnabled ? Theme.surfaceHigh : Theme.error

        Text {
            id: badgeText
            anchors.centerIn: parent
            text: root.unseen > 99 ? "99+" : root.unseen
            color: NotificationService.dndEnabled ? Theme.text : Theme.background
            font.family: Theme.fontText
            font.pixelSize: 9
            font.weight: Font.Bold
        }
    }

    MouseArea {
        anchors.fill: parent
        anchors.margins: -4
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        cursorShape: Qt.PointingHandCursor
        // Left: history. Right: toggle do not disturb.
        onClicked: mouse => {
            if (mouse.button === Qt.RightButton)
                NotificationService.toggleDnd();
            else
                NotificationService.toggleHistory(root.screenName);
        }
    }
}
