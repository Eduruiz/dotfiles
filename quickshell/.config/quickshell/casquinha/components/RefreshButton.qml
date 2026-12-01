// Ported from lyne-dots (https://github.com/caioax/lyne-dots, GPL-3.0), adapted for casquinha.
pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import qs.services

Rectangle {
    id: root

    property bool loading: false
    property int size: 36
    property string tooltipText: "Refresh"

    signal clicked

    implicitWidth: size
    implicitHeight: size
    Layout.preferredWidth: size
    Layout.preferredHeight: size
    radius: Theme.radius

    color: {
        if (root.loading)
            return Theme.accentColor;
        if (mouseArea.containsMouse)
            return Theme.surface2Color;
        return Theme.surface1Color;
    }

    Behavior on color {
        enabled: !Theme.themeTransitioning
        ColorAnimation { duration: Theme.animDurationShort }
    }

    // Refresh Icon (visible when NOT loading)
    Text {
        anchors.centerIn: parent
        text: "refresh"
        font.family: Theme.fontIcon
        font.pixelSize: Theme.fontSizeIcon
        color: Theme.textColor
        visible: !root.loading
    }

    // Spinner (visible when loading)
    Spinner {
        anchors.centerIn: parent
        running: root.loading
        size: Theme.fontSizeIcon
        color: Theme.textReverseColor
    }

    MouseArea {
        id: mouseArea
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }
}
