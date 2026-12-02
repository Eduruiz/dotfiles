// Bar icon for pending updates: count badge, hidden when everything is up to
// date (the panel still opens with Super+U).

import QtQuick
import qs.services

Item {
    id: root

    property var barWindow
    readonly property string screenName: barWindow?.screen?.name ?? ""
    readonly property bool open: UpdateService.popupOn !== "" && UpdateService.popupOn === screenName
    readonly property int count: UpdateService.total

    visible: count > 0 || UpdateService.running !== "" || open
    implicitWidth: visible ? Theme.iconSize + 4 : 0
    implicitHeight: Theme.iconSize + 4

    Icon {
        id: icon
        anchors.centerIn: parent
        text: "system_update_alt"
        filled: root.open
        color: root.open ? Theme.primary : Theme.text
    }

    Rectangle {
        visible: root.count > 0
        anchors.horizontalCenter: icon.right
        anchors.verticalCenter: icon.top
        anchors.horizontalCenterOffset: -3
        anchors.verticalCenterOffset: 4
        height: 14
        width: Math.max(height, badgeText.implicitWidth + 6)
        radius: height / 2
        color: UpdateService.hasWarnings ? Theme.warningColor : Theme.primary

        Text {
            id: badgeText
            anchors.centerIn: parent
            text: root.count > 99 ? "99+" : root.count
            color: Theme.background
            font.family: Theme.fontText
            font.pixelSize: 9
            font.weight: Font.Bold
        }
    }

    MouseArea {
        anchors.fill: parent
        anchors.margins: -4
        cursorShape: Qt.PointingHandCursor
        onClicked: UpdateService.togglePopup(root.screenName)
    }
}
