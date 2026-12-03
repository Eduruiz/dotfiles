// Round button with a Material icon. `accent` = emphasized (primary background).

import QtQuick
import qs.services

Rectangle {
    id: root
    property string icon
    property bool accent: false
    property bool active: false      // "on" state (e.g. shuffle enabled)
    property int size: 34
    property bool enabled: true
    // Overridable colors (e.g. the player uses colors taken from the cover).
    property color accentColor: Theme.primary
    property color accentIconColor: Theme.textOnPrimary
    property color activeColor: Theme.primaryContainer
    property color activeIconColor: Theme.textOnPrimaryContainer
    property color iconColor: Theme.text
    property color hoverColor: Theme.surfaceHigh
    signal clicked

    width: size
    height: size
    radius: size / 2
    opacity: enabled ? 1 : 0.4
    color: accent ? accentColor : active ? activeColor : mouse.containsMouse ? hoverColor : "transparent"
    Behavior on color {
        ColorAnimation {
            duration: 120
        }
    }

    Icon {
        anchors.centerIn: parent
        text: root.icon
        filled: root.accent || root.active
        size: root.size * 0.55
        color: root.accent ? root.accentIconColor : root.active ? root.activeIconColor : root.iconColor
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        enabled: root.enabled
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }

    // Keyboard: in the focus chain of keyboard-driven panels; Enter/Space click
    activeFocusOnTab: enabled && visible
    Keys.onReturnPressed: if (root.enabled)
        root.clicked()
    Keys.onEnterPressed: if (root.enabled)
        root.clicked()
    Keys.onSpacePressed: if (root.enabled)
        root.clicked()
    FocusRing {}
}
