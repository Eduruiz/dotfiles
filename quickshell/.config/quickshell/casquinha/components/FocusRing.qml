// Keyboard focus ring around its parent: shown while the parent has active
// focus (panels driven by the keyboard: quick settings, …).

import QtQuick
import qs.services

Rectangle {
    property bool shown: parent?.activeFocus ?? false
    property real gap: 3
    property real baseRadius: parent?.radius ?? Theme.radius

    anchors.fill: parent
    anchors.margins: -gap
    radius: baseRadius + gap
    color: "transparent"
    border.width: 2
    border.color: Theme.primary
    opacity: shown ? 1 : 0
    Behavior on opacity {
        NumberAnimation {
            duration: 100
        }
    }
}
