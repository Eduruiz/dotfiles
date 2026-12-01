// Keep-alive page slot for QuickSettingsPanel: created on first visit, then
// the current page slides/fades in and the others out.

import QtQuick

Loader {
    id: slot
    // The panel (for `page` and `visited`).
    property var panel

    required property string name
    width: parent.width
    active: slot.panel?.visited?.[name] === true
    asynchronous: false
    readonly property bool current: slot.panel?.page === name
    opacity: current ? 1 : 0
    x: current ? 0 : (name === "home" ? -24 : 24)
    visible: opacity > 0.01
    enabled: current
    Behavior on opacity {
        NumberAnimation {
            duration: 180
            easing.type: Easing.OutCubic
        }
    }
    Behavior on x {
        NumberAnimation {
            duration: 220
            easing.type: Easing.OutCubic
        }
    }
}
