// Ported from lyne-dots (https://github.com/caioax/lyne-dots, GPL-3.0), adapted for casquinha.
import QtQuick
import qs.services

// Count and chevron that open and close a conversation (history and popups).
// The count shows from two messages on
Rectangle {
    id: root

    property int count: 1
    property bool expanded: false

    signal clicked

    implicitWidth: row.implicitWidth + Theme.padding * 3
    implicitHeight: Theme.fontSizeSmall + Theme.padding * 2
    radius: height / 2
    color: mouse.containsMouse ? Qt.lighter(Theme.accentColor, 1.1) : Theme.accentColor

    Behavior on color {
        enabled: !Theme.themeTransitioning
        ColorAnimation {
            duration: Theme.animDurationShort
        }
    }

    Row {
        id: row
        anchors.centerIn: parent
        spacing: Math.round(Theme.padding / 2)

        Text {
            visible: root.count > 1
            anchors.verticalCenter: parent.verticalCenter
            text: root.count
            font.family: Theme.font
            font.pixelSize: Theme.fontSizeSmall
            font.bold: true
            color: Theme.textReverseColor
        }

        // md-chevron_down, turning up while open
        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: "expand_more"
            font.family: Theme.fontIcon
            font.pixelSize: Theme.fontSizeNormal
            color: Theme.textReverseColor
            rotation: root.expanded ? 180 : 0

            Behavior on rotation {
                NumberAnimation {
                    duration: Theme.animDuration
                    easing.type: Easing.OutCubic
                }
            }
        }
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }
}
