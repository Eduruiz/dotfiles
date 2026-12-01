// Ported from lyne-dots (https://github.com/caioax/lyne-dots, GPL-3.0), adapted for casquinha.
import QtQuick
import qs.services

// Round ⋮ button that opens an item's menu, or another glyph for a direct
// action (danger tints it red on hover, for a dismiss or delete)
Rectangle {
    id: root

    // ⋮
    property string icon: "more_vert"
    property bool danger: false
    readonly property bool hovered: mouse.containsMouse

    signal clicked

    implicitWidth: Theme.fontSizeIconSmall + Theme.padding * 2
    implicitHeight: implicitWidth
    radius: width / 2
    color: hovered ? Theme.surface2Color : Qt.alpha(Theme.surface2Color, 0)

    Text {
        anchors.centerIn: parent
        text: root.icon
        font.family: Theme.fontIcon
        font.pixelSize: Theme.fontSizeNormal
        color: root.hovered ? (root.danger ? Theme.errorColor : Theme.textColor) : Theme.subtextColor
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }
}
