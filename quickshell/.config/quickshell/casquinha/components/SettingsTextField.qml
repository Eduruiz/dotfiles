// Text setting: saved on Enter or when the field loses focus (`committed`);
// Esc there drops the edit.
//
//   SettingsTextField { text: …; placeholder: "~/Pictures"; onCommitted: t => … }

import QtQuick
import qs.services

Rectangle {
    id: root

    property string text
    property string placeholder: ""
    signal committed(string text)

    implicitWidth: 320
    implicitHeight: 40
    radius: 12
    color: Theme.surfaceHigh
    border.width: input.activeFocus ? 2 : 0
    border.color: Theme.primary

    TextInput {
        id: input
        anchors.fill: parent
        anchors.leftMargin: 14
        anchors.rightMargin: 14
        verticalAlignment: TextInput.AlignVCenter
        text: root.text
        clip: true
        color: Theme.text
        selectionColor: Theme.primary
        selectedTextColor: Theme.textOnPrimary
        font.family: Theme.fontText
        font.pixelSize: Theme.fontSize - 2
        activeFocusOnTab: true
        selectByMouse: true

        function commit() {
            if (text !== root.text)
                root.committed(text);
        }
        onAccepted: commit()
        onActiveFocusChanged: if (!activeFocus)
            commit()
        Keys.onEscapePressed: event => {
            if (text !== root.text) {
                text = root.text;
                event.accepted = true;
            } else {
                event.accepted = false;
            }
        }

        Text {
            anchors.verticalCenter: parent.verticalCenter
            visible: input.text === ""
            text: root.placeholder
            color: Theme.textMuted
            opacity: 0.7
            font: input.font
        }
    }
}
