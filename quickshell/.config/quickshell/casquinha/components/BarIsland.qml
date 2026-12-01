// Bar "island": rounded background grouping widgets (idea from lyne-dots).

import QtQuick
import qs.services

Rectangle {
    id: root
    default property alias content: row.data
    property int padding: 10

    implicitWidth: row.implicitWidth + padding * 2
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
