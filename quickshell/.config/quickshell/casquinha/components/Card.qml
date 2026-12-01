// Ported from lyne-dots (https://github.com/caioax/lyne-dots, GPL-3.0), adapted for casquinha.
pragma ComponentBehavior: Bound
import QtQuick
import qs.services
import QtQuick.Layouts

// Rounded surface used by the sections of popups (system monitor, calendar...)
Rectangle {
    id: root

    default property alias content: layout.data
    property alias spacing: layout.spacing
    readonly property int padding: Theme.padding * 2

    implicitWidth: layout.implicitWidth + padding * 2
    implicitHeight: layout.implicitHeight + padding * 2
    radius: Theme.radiusLarge
    color: Theme.cardColor

    ColumnLayout {
        id: layout
        anchors.fill: parent
        anchors.margins: root.padding
        spacing: Theme.spacing
    }
}
