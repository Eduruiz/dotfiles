// Bar "island": rounded background grouping widgets (idea from lyne-dots).
// `shown` fades it in and out, and its width grows and shrinks with it so
// the islands beside it slide instead of jumping.

import QtQuick
import qs.services

Rectangle {
    id: root
    default property alias content: row.data
    property int padding: 10
    property bool shown: true

    // 0 hidden … 1 shown
    property real reveal: shown ? 1 : 0
    Behavior on reveal {
        NumberAnimation {
            duration: 180
            easing.type: Easing.OutCubic
        }
    }

    visible: reveal > 0
    opacity: reveal
    clip: reveal < 1
    implicitWidth: (row.implicitWidth + padding * 2) * reveal
    implicitHeight: Theme.barHeight - 8
    radius: height / 2
    color: Theme.surface
    Behavior on color {
        ColorAnimation {
            duration: Theme.colorAnimMs
        }
    }

    Row {
        id: row
        anchors.centerIn: parent
        spacing: Theme.spacing
    }
}
