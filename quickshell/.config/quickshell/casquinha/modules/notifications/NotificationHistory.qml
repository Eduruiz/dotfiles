// Ported from lyne-dots (https://github.com/caioax/lyne-dots, GPL-3.0), adapted for casquinha.
pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import qs.services
import qs.components

// The whole notification history, as the bell's popup shows it: a header
// with do not disturb and clear, then the conversations
Item {
    id: root

    property real availableHeight: 0

    signal closeWindow

    implicitHeight: main.implicitHeight

    ColumnLayout {
        id: main
        anchors.left: parent.left
        anchors.right: parent.right
        spacing: Theme.spacing

        PageHeader {
            id: header

            Layout.bottomMargin: Theme.padding
            showBack: false
            // md-bell_off / md-bell
            icon: NotificationService.dndEnabled ? "notifications_off" : "notifications"
            title: "Notifications"
            subtitle: {
                const count = NotificationService.count;
                const apps = NotificationService.groupNames.length;
                const text = count === 0 ? "Nothing new" : `${count} ${count === 1 ? "notification" : "notifications"} · ${apps} ${apps === 1 ? "app" : "apps"}`;
                return NotificationService.dndEnabled ? `${text} · Do not disturb` : text;
            }

            // md-bell_sleep: do not disturb
            ActionButton {
                size: header.boxSize
                icon: "bedtime"
                baseColor: NotificationService.dndEnabled ? Theme.accentColor : Theme.surface1Color
                hoverColor: NotificationService.dndEnabled ? Qt.lighter(Theme.accentColor, 1.1) : Theme.surface2Color
                textColor: NotificationService.dndEnabled ? Theme.textReverseColor : Theme.textColor
                onClicked: NotificationService.toggleDnd()
            }

            // md-notification_clear_all
            ClearButton {
                visible: NotificationService.count > 0
                icon: "clear_all"
                text: "Clear"
                implicitHeight: header.boxSize
                onClicked: NotificationService.clearAll()
            }
        }

        NotificationList {
            visible: NotificationService.count > 0
            Layout.fillWidth: true
            maxHeight: root.availableHeight - header.implicitHeight - header.Layout.bottomMargin - main.spacing
            onActionTriggered: root.closeWindow()
        }

        Card {
            visible: NotificationService.count === 0
            Layout.fillWidth: true

            // md-bell_outline
            Text {
                Layout.alignment: Qt.AlignHCenter
                Layout.topMargin: Theme.spacing
                text: "notifications_none"
                font.family: Theme.fontIcon
                font.pixelSize: Theme.fontSizeIcon
                color: Theme.subtextColor
            }

            Text {
                Layout.alignment: Qt.AlignHCenter
                Layout.bottomMargin: Theme.spacing
                text: "No notifications"
                font.family: Theme.font
                font.pixelSize: Theme.fontSizeSmall
                color: Theme.subtextColor
            }
        }
    }
}
