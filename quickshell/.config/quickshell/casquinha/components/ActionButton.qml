// Ported from lyne-dots (https://github.com/caioax/lyne-dots, GPL-3.0), adapted for casquinha.
pragma ComponentBehavior: Bound
import QtQuick
import qs.services
import QtQuick.Layouts

Rectangle {
    id: root

    property string icon: ""
    property string text: ""
    property color baseColor: Theme.surface1Color
    property color hoverColor: Theme.surface2Color
    property color textColor: Theme.textColor
    property color hoverTextColor: root.textColor
    property int size: 36
    property int iconSize: Theme.fontSizeIconSmall

    readonly property bool hovered: mouseArea.containsMouse
    readonly property bool pressed: mouseArea.pressed

    signal clicked

    implicitHeight: size
    implicitWidth: root.text !== "" ? contentRow.implicitWidth + 16 : size
    Layout.preferredHeight: size
    Layout.preferredWidth: implicitWidth
    radius: Theme.radius

    color: mouseArea.containsMouse ? root.hoverColor : root.baseColor

    Behavior on color {
        enabled: !Theme.themeTransitioning
        ColorAnimation {
            duration: Theme.animDurationShort
        }
    }

    Behavior on border.color {
        enabled: !Theme.themeTransitioning
        ColorAnimation {
            duration: Theme.animDurationShort
        }
    }

    RowLayout {
        id: contentRow
        anchors.centerIn: parent
        spacing: 6

        Text {
            visible: root.icon !== ""
            text: root.icon
            font.family: Theme.fontIcon
            font.pixelSize: root.iconSize
            color: mouseArea.containsMouse ? root.hoverTextColor : root.textColor
        }

        Text {
            visible: root.text !== ""
            text: root.text
            font.family: Theme.font
            font.pixelSize: Theme.fontSizeSmall
            font.bold: true
            color: mouseArea.containsMouse ? root.hoverTextColor : root.textColor
        }
    }

    MouseArea {
        id: mouseArea
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }

    // Keyboard: in the focus chain of keyboard-driven panels; Enter/Space click
    activeFocusOnTab: visible
    Keys.onReturnPressed: root.clicked()
    Keys.onEnterPressed: root.clicked()
    Keys.onSpacePressed: root.clicked()
    FocusRing {}
}
