// Simple slider (0–1): track + fill + knob.
// Emits moved(v) on click/drag; `value` is controlled from outside.

import QtQuick
import qs.services

Item {
    id: root
    property real value: 0
    property bool enabled: true
    property color fillColor: Theme.primary
    property int thickness: 4
    signal moved(real v)

    implicitHeight: 16
    implicitWidth: 120

    readonly property real shown: drag.pressed ? drag.dragValue : Math.max(0, Math.min(1, value))

    Rectangle {
        id: track
        anchors.verticalCenter: parent.verticalCenter
        width: parent.width
        height: root.thickness
        radius: height / 2
        color: Theme.outline

        Rectangle {
            width: parent.width * root.shown
            height: parent.height
            radius: parent.radius
            color: root.fillColor
        }
    }

    Rectangle {
        visible: root.enabled
        x: root.shown * (root.width - width)
        anchors.verticalCenter: parent.verticalCenter
        width: drag.containsMouse || drag.pressed ? 14 : 10
        height: width
        radius: width / 2
        color: root.fillColor
        Behavior on width {
            NumberAnimation {
                duration: 120
            }
        }
    }

    MouseArea {
        id: drag
        anchors.fill: parent
        anchors.margins: -4
        enabled: root.enabled
        hoverEnabled: true
        cursorShape: root.enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
        property real dragValue: 0

        function valueAt(x) {
            return Math.max(0, Math.min(1, (x - 4) / root.width));
        }
        onPressed: mouse => dragValue = valueAt(mouse.x)
        onPositionChanged: mouse => {
            if (pressed)
                dragValue = valueAt(mouse.x);
        }
        onReleased: root.moved(dragValue)
    }
}
