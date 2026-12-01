// Ported from lyne-dots (https://github.com/caioax/lyne-dots, GPL-3.0), adapted for casquinha.
pragma ComponentBehavior: Bound
import QtQuick
import qs.services

// Small round glyph button (expand, dismiss...)
Rectangle {
    id: root

    required property string icon
    property color iconColor: Theme.subtextColor
    readonly property bool hovered: mouseArea.containsMouse
    signal clicked

    implicitWidth: Theme.fontSizeNormal + Theme.padding
    implicitHeight: implicitWidth
    radius: height / 2
    color: mouseArea.containsMouse ? Theme.surface2Color : Qt.alpha(Theme.surface2Color, 0)

    Behavior on color {
        enabled: !Theme.themeTransitioning
        ColorAnimation {
            duration: Theme.animDurationShort
        }
    }

    Text {
        anchors.centerIn: parent
        text: root.icon
        font.family: Theme.fontIcon
        font.pixelSize: Theme.fontSizeSmall
        color: root.iconColor
    }

    MouseArea {
        id: mouseArea
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }
}
