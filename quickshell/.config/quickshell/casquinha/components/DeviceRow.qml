// Ported from lyne-dots (https://github.com/caioax/lyne-dots, GPL-3.0), adapted for casquinha.
pragma ComponentBehavior: Bound
import QtQuick
import qs.services
import QtQuick.Layouts
import QtQuick.Controls

// Compact device/network line for lists inside a Card: icon box (or a
// ring, e.g. signal or battery, with ring >= 0), title, subtitle, optional
// trailing text, lock and a ⋮ menu ({ text, icon, action, color })
Item {
    id: root

    property string icon: ""
    property string title: ""
    property string subtitle: ""
    property bool active: false
    property bool connecting: false
    property bool secured: false
    property var menuModel: []
    // 0–100 draws a ring around the icon instead of the box (-1)
    property real ring: -1
    property color ringColor: Theme.accentColor
    property color ringTrackColor: Theme.surface2Color
    property string trailing: ""

    signal clicked
    signal menuAction(string action)

    readonly property int boxSize: Theme.fontSizeIconSmall * 2
    readonly property color stateColor: connecting ? Theme.warningColor : Theme.accentColor

    Layout.fillWidth: true
    implicitHeight: boxSize + Theme.padding * 2

    Rectangle {
        anchors.fill: parent
        anchors.leftMargin: -Theme.padding
        anchors.rightMargin: -Theme.padding
        radius: Theme.radiusLarge
        color: Theme.surface1Color
        opacity: mouseArea.containsMouse || menuButton.hovered || menu.opened || root.activeFocus ? 1 : 0
        border.width: root.activeFocus ? 2 : 0
        border.color: Theme.primary

        Behavior on opacity {
            NumberAnimation {
                duration: Theme.animDurationShort
            }
        }
    }

    MouseArea {
        id: mouseArea
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }

    // Keyboard: Enter/Space do what a click does
    activeFocusOnTab: visible
    Keys.onReturnPressed: root.clicked()
    Keys.onEnterPressed: root.clicked()
    Keys.onSpacePressed: root.clicked()

    RowLayout {
        anchors.fill: parent
        spacing: Theme.spacing + Theme.padding

        ProgressRing {
            visible: root.ring >= 0 && !root.connecting
            Layout.preferredWidth: root.boxSize
            Layout.preferredHeight: root.boxSize
            value: Math.max(0, root.ring)
            strokeWidth: Math.round(Theme.padding / 2)
            color: root.ringColor
            trackColor: root.ringTrackColor

            Text {
                anchors.centerIn: parent
                text: root.icon
                font.family: Theme.fontIcon
                font.pixelSize: Theme.fontSizeLarge
                color: root.ringColor
            }
        }

        Rectangle {
            visible: root.ring < 0 || root.connecting
            implicitWidth: root.boxSize
            implicitHeight: root.boxSize
            radius: Theme.radiusLarge
            color: root.active || root.connecting ? root.stateColor : Theme.surface1Color

            Behavior on color {
                enabled: !Theme.themeTransitioning
                ColorAnimation {
                    duration: Theme.animDurationShort
                }
            }

            Text {
                anchors.centerIn: parent
                visible: !root.connecting
                text: root.icon
                font.family: Theme.fontIcon
                font.pixelSize: Theme.fontSizeIconSmall
                color: root.active ? Theme.textReverseColor : Theme.textColor
            }

            Spinner {
                anchors.centerIn: parent
                running: root.connecting
                size: Theme.fontSizeIconSmall
                color: Theme.textReverseColor
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 0

            Text {
                Layout.fillWidth: true
                text: root.title
                font.family: Theme.font
                font.pixelSize: Theme.fontSizeNormal
                font.bold: root.active
                color: Theme.textColor
                elide: Text.ElideRight
            }

            Text {
                Layout.fillWidth: true
                visible: text !== ""
                text: root.subtitle
                font.family: Theme.font
                font.pixelSize: Theme.fontSizeSmall
                color: root.active || root.connecting ? root.stateColor : Theme.subtextColor
                elide: Text.ElideRight
            }
        }

        Text {
            visible: root.trailing !== ""
            text: root.trailing
            font.family: Theme.font
            font.pixelSize: Theme.fontSizeSmall
            font.bold: true
            color: Theme.subtextColor
        }

        Text {
            visible: root.secured
            text: "lock"
            font.family: Theme.fontIcon
            font.pixelSize: Theme.fontSizeSmall
            color: Theme.subtextColor
        }

        // ⋮ menu
        ActionButton {
            id: menuButton
            visible: root.menuModel.length > 0 && !root.connecting
            size: root.boxSize
            icon: "more_vert"
            baseColor: Qt.alpha(Theme.surface2Color, 0)
            hoverColor: Theme.surface2Color
            textColor: Theme.subtextColor
            hoverTextColor: Theme.textColor
            onClicked: menu.opened ? menu.close() : menu.open()

            Popup {
                id: menu

                x: parent.width - width
                y: parent.height + Theme.padding
                width: Math.max(menuColumn.implicitWidth, root.boxSize * 4) + Theme.padding * 2
                padding: Theme.padding

                background: Rectangle {
                    color: Theme.cardColor
                    border.width: 1
                    border.color: Theme.surface2Color
                    radius: Theme.radius
                }

                contentItem: ColumnLayout {
                    id: menuColumn
                    spacing: Math.round(Theme.padding / 3)

                    Repeater {
                        model: root.menuModel

                        Rectangle {
                            id: menuItem

                            required property var modelData
                            readonly property color itemColor: modelData.color ?? Theme.textColor

                            Layout.fillWidth: true
                            implicitWidth: itemRow.implicitWidth + Theme.spacing * 2
                            implicitHeight: Theme.fontSizeSmall + Theme.padding * 3
                            radius: Theme.radiusSmall
                            color: itemMouse.containsMouse ? Theme.surface1Color : "transparent"

                            RowLayout {
                                id: itemRow
                                anchors.fill: parent
                                anchors.leftMargin: Theme.spacing
                                anchors.rightMargin: Theme.spacing
                                spacing: Theme.spacing

                                Text {
                                    text: menuItem.modelData.icon ?? ""
                                    font.family: Theme.fontIcon
                                    font.pixelSize: Theme.fontSizeNormal
                                    color: menuItem.itemColor
                                }

                                Text {
                                    Layout.fillWidth: true
                                    text: menuItem.modelData.text
                                    font.family: Theme.font
                                    font.pixelSize: Theme.fontSizeSmall
                                    color: menuItem.itemColor
                                }
                            }

                            MouseArea {
                                id: itemMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    menu.close();
                                    root.menuAction(menuItem.modelData.action);
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
