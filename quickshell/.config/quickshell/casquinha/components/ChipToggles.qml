// Several options that can each be on or off (OCR languages, power menu
// entries). Keyboard: each chip is in the focus chain, Enter/Space toggle.
//
//   ChipToggles { options: [{ key, label }]; selected: [...]; onToggledKey: k => … }

pragma ComponentBehavior: Bound

import QtQuick
import qs.services

Flow {
    id: root

    property var options: []
    property var selected: []
    signal toggledKey(string key)

    spacing: 8

    Repeater {
        model: root.options

        Rectangle {
            id: chip
            required property var modelData
            readonly property bool on: root.selected.includes(modelData.key)

            implicitWidth: row.implicitWidth + 24
            implicitHeight: 34
            radius: 17
            color: on ? Qt.alpha(Theme.primary, 0.25) : chipHover.hovered ? Theme.surfaceHigh : "transparent"
            border.width: 1
            border.color: on ? Qt.alpha(Theme.primary, 0.6) : Qt.alpha(Theme.text, 0.18)

            activeFocusOnTab: true
            Keys.onReturnPressed: root.toggledKey(modelData.key)
            Keys.onEnterPressed: root.toggledKey(modelData.key)
            Keys.onSpacePressed: root.toggledKey(modelData.key)
            FocusRing {}

            Row {
                id: row
                anchors.centerIn: parent
                spacing: 6
                Icon {
                    anchors.verticalCenter: parent.verticalCenter
                    visible: chip.on
                    text: "check"
                    size: 16
                    color: Theme.primary
                }
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: chip.modelData.label
                    color: chip.on ? Theme.primary : Theme.text
                    font.family: Theme.fontText
                    font.pixelSize: Theme.fontSize - 2
                }
            }
            HoverHandler {
                id: chipHover
                cursorShape: Qt.PointingHandCursor
            }
            TapHandler {
                onTapped: root.toggledKey(chip.modelData.key)
            }
        }
    }
}
