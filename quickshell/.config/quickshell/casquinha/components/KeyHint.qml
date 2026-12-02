// Ported from lyne-dots (https://github.com/caioax/lyne-dots, GPL-3.0), adapted for casquinha.
import QtQuick
import qs.services
import QtQuick.Layouts

// Keycap + what it does, for footers (power countdown, screenshot, monitor
// confirmation)
RowLayout {
    id: root

    property string keys
    property string label

    spacing: Theme.padding

    Rectangle {
        implicitWidth: Math.max(implicitHeight, keyText.implicitWidth + Theme.padding * 2)
        implicitHeight: keyText.implicitHeight + Theme.padding
        radius: Theme.radiusSmall
        color: Theme.surface1Color

        Text {
            id: keyText
            anchors.centerIn: parent
            text: root.keys
            font.family: Theme.font
            font.pixelSize: Theme.fontSizeSmall
            font.bold: true
            color: Theme.subtextColor
        }
    }

    Text {
        text: root.label
        font.family: Theme.font
        font.pixelSize: Theme.fontSizeSmall
        color: Theme.mutedColor
    }
}
