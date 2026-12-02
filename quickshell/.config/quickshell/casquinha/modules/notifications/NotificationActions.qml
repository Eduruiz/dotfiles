// Ported from lyne-dots (https://github.com/caioax/lyne-dots, GPL-3.0), adapted for casquinha.
pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import QtQuick.Layouts
import Quickshell.Widgets
import qs.services

// Row of action buttons. With includeDefault the app's default action is
// offered too (as "Open"), for places where a click doesn't trigger it.
// Compact buttons (history) hug their text instead of sharing the width.
RowLayout {
    id: root

    required property var notif
    property bool includeDefault: false
    property bool compact: false
    // Keyboard: index of the chip Enter would press (-1 = none)
    property int highlighted: -1

    // notif is null for a moment while a dismissed conversation leaves
    readonly property var actions: (includeDefault ? root.notif?.listedActions : root.notif?.buttonActions) ?? []

    signal triggered

    visible: actions.length > 0
    spacing: Theme.padding

    Repeater {
        model: root.actions

        Rectangle {
            id: pill

            required property var modelData
            required property int index
            readonly property string iconSource: root.notif?.hasActionIcons ? Quickshell.iconPath(modelData.identifier, true) : ""

            Layout.fillWidth: !root.compact
            implicitWidth: pillRow.implicitWidth + Theme.padding * 4
            implicitHeight: Theme.fontSizeSmall + Theme.padding * 3
            radius: Theme.radius
            color: pillMouse.containsMouse ? Theme.surface2Color : Theme.surface1Color
            border.width: root.highlighted === index ? 2 : 0
            border.color: Theme.accentColor

            Behavior on color {
                enabled: !Theme.themeTransitioning
                ColorAnimation {
                    duration: Theme.animDurationShort
                }
            }

            RowLayout {
                id: pillRow
                anchors.centerIn: parent
                width: Math.min(implicitWidth, parent.width - Theme.padding * 2)
                spacing: Theme.padding

                IconImage {
                    visible: pill.iconSource !== ""
                    implicitSize: Theme.fontSizeNormal
                    source: pill.iconSource
                }

                Text {
                    Layout.fillWidth: true
                    text: pill.modelData.text || "Open"
                    font.family: Theme.font
                    font.pixelSize: Theme.fontSizeSmall
                    font.bold: true
                    color: Theme.textColor
                    elide: Text.ElideRight
                    horizontalAlignment: Text.AlignHCenter
                }
            }

            MouseArea {
                id: pillMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    root.notif.invokeAction(pill.modelData);
                    root.triggered();
                }
            }
        }
    }
}
