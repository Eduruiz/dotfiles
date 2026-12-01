// Ported from lyne-dots (https://github.com/caioax/lyne-dots, GPL-3.0), adapted for casquinha.
pragma ComponentBehavior: Bound
import QtQuick
import qs.services
import QtQuick.Layouts

RowLayout {
    id: root

    required property string icon
    required property string title
    property string subtitle: ""
    property color iconColor: Theme.accentColor
    default property alias trailing: trailingSlot.data

    Layout.fillWidth: true
    spacing: Theme.spacing

    Text {
        text: root.icon
        font.family: Theme.fontIcon
        font.pixelSize: Theme.fontSizeLarge
        color: root.iconColor

        Behavior on color {
            enabled: !Theme.themeTransitioning
            ColorAnimation {
                duration: Theme.animDuration
            }
        }
    }

    Text {
        text: root.title
        font.family: Theme.font
        font.pixelSize: Theme.fontSizeNormal
        font.bold: true
        color: Theme.textColor
    }

    Text {
        Layout.fillWidth: true
        visible: root.subtitle !== ""
        text: root.subtitle
        font.family: Theme.font
        font.pixelSize: Theme.fontSizeSmall
        color: Theme.subtextColor
        elide: Text.ElideRight
    }

    Item {
        visible: root.subtitle === ""
        Layout.fillWidth: true
    }

    RowLayout {
        id: trailingSlot
        spacing: Theme.padding
    }
}
