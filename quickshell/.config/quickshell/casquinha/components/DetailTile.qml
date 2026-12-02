// Ported from lyne-dots (https://github.com/caioax/lyne-dots, GPL-3.0), adapted for casquinha.
pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import qs.services

// Small labeled value (icon + label over a bold value) for detail grids,
// like the weather's humidity, wind or UV. `icon` is a Material Symbols name.
Rectangle {
    id: tile

    required property string icon
    required property string label
    required property string value
    property color accent: Theme.accentColor

    Layout.fillWidth: true
    implicitHeight: tileColumn.implicitHeight + Theme.padding * 2
    radius: Theme.radius
    color: Qt.alpha(Theme.surface2Color, 0.6)

    ColumnLayout {
        id: tileColumn
        anchors.fill: parent
        anchors.margins: Theme.padding
        anchors.leftMargin: Theme.padding * 2
        spacing: 0

        RowLayout {
            spacing: Theme.padding

            Icon {
                text: tile.icon
                size: Theme.fontSizeSmall + 2
                filled: true
                color: tile.accent
            }

            Text {
                text: tile.label
                font.family: Theme.font
                font.pixelSize: Theme.fontSizeSmall
                color: Theme.subtextColor
            }
        }

        Text {
            Layout.fillWidth: true
            text: tile.value
            font.family: Theme.font
            font.pixelSize: Theme.fontSizeNormal
            font.bold: true
            color: Theme.textColor
            elide: Text.ElideRight
        }
    }
}
