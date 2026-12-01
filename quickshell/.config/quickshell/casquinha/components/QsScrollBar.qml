// Ported from lyne-dots (https://github.com/caioax/lyne-dots, GPL-3.0), adapted for casquinha.
import QtQuick
import qs.services
import QtQuick.Controls

// Themed vertical scrollbar: a thin visible handle at rest that gets
// stronger on hover and while dragging. With `autoHide` it only shows while
// scrolling, while `peek` is set (e.g. the pointer is over the list) and a
// moment after
ScrollBar {
    id: root

    property bool autoHide: false
    property bool peek: false
    readonly property bool _wanted: !autoHide || active || peek || hovered || pressed
    property bool _shown: !autoHide

    on_WantedChanged: {
        if (_wanted) {
            hideTimer.stop();
            _shown = true;
        } else {
            hideTimer.restart();
        }
    }

    policy: ScrollBar.AsNeeded
    padding: Math.round(Theme.padding / 3)

    background: Item {}

    // The style fades the handle out when idle through these
    states: []
    transitions: []

    contentItem: Rectangle {
        implicitWidth: Math.round(Theme.padding * 2 / 3)
        implicitHeight: implicitWidth
        radius: width / 2
        color: root.pressed ? Theme.surface3Color : root.hovered ? Theme.surface2Color : Qt.alpha(Theme.surface2Color, 0.7)
        visible: root.size < 1
        opacity: root._shown ? 1 : 0

        Behavior on opacity {
            NumberAnimation {
                duration: Theme.animDuration
            }
        }

        Behavior on color {
            enabled: !Theme.themeTransitioning
            ColorAnimation {
                duration: Theme.animDurationShort
            }
        }
    }

    Timer {
        id: hideTimer

        interval: Theme.animDurationLong * 2
        onTriggered: root._shown = false
    }
}
