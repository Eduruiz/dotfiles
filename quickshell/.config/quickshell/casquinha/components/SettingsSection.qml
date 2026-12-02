// A group of settings: a title, an optional note, then its rows in a card.
//
//   SettingsSection { title: "Wallpaper"; SettingsRow { … } }

import QtQuick
import QtQuick.Layouts
import qs.services

ColumnLayout {
    id: root

    property string title
    property string note: ""
    default property alias content: body.data

    Layout.fillWidth: true
    spacing: 8

    Text {
        text: root.title
        color: Theme.text
        font.family: Theme.fontText
        font.pixelSize: Theme.fontSize + 1
        font.weight: Font.DemiBold
    }
    Text {
        Layout.fillWidth: true
        visible: root.note !== ""
        text: root.note
        wrapMode: Text.Wrap
        color: Theme.textMuted
        font.family: Theme.fontText
        font.pixelSize: Theme.fontSize - 3
    }

    Rectangle {
        Layout.fillWidth: true
        implicitHeight: body.implicitHeight + 24
        radius: 18
        color: Theme.surface

        ColumnLayout {
            id: body
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.margins: 12
            spacing: 12
        }
    }
}
