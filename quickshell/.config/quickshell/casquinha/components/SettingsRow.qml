// One setting: label and description on the left, its control on the right
// (or below, with `stacked`, for wide controls).
//
//   SettingsRow { title: "Apply to kitty"; QsSwitch { … } }

import QtQuick
import QtQuick.Layouts
import qs.services

GridLayout {
    id: root

    property string title
    property string description: ""
    property bool stacked: false
    default property alias control: slot.data

    Layout.fillWidth: true
    columns: stacked ? 1 : 2
    columnSpacing: 16
    rowSpacing: 8

    ColumnLayout {
        Layout.fillWidth: true
        Layout.alignment: Qt.AlignVCenter
        spacing: 1
        Text {
            Layout.fillWidth: true
            text: root.title
            wrapMode: Text.Wrap
            color: Theme.text
            font.family: Theme.fontText
            font.pixelSize: Theme.fontSize - 1
            font.weight: Font.Medium
        }
        Text {
            Layout.fillWidth: true
            visible: root.description !== ""
            text: root.description
            wrapMode: Text.Wrap
            color: Theme.textMuted
            font.family: Theme.fontText
            font.pixelSize: Theme.fontSize - 3
        }
    }

    Item {
        id: slot
        Layout.alignment: root.stacked ? Qt.AlignLeft : (Qt.AlignRight | Qt.AlignVCenter)
        Layout.fillWidth: root.stacked
        implicitWidth: childrenRect.width
        implicitHeight: childrenRect.height
    }
}
