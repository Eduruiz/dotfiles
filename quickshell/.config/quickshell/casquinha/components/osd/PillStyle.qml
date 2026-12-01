// Ported from lyne-dots (https://github.com/caioax/lyne-dots, GPL-3.0), adapted for casquinha.
pragma ComponentBehavior: Bound
import QtQuick
import qs.services
import QtQuick.Layouts
import qs.components

// OSD capsule: icon badge, level bar and percentage
Rectangle {
    id: root

    property real value: 0
    // Level at the end of the scale (above 1: volume boost)
    property real max: 1
    property bool muted: false
    property string icon: ""
    // Line above the level bar (device name), "" for none
    property string caption: ""
    // Text instead of a level (keyboard layout): the line under the caption
    // and a short tag where the percentage goes
    property string text: ""
    property string badge: ""

    readonly property color tone: muted ? Theme.mutedColor : Theme.accentColor
    readonly property bool boosted: value > 1.005
    readonly property color textTone: muted ? Theme.mutedColor : boosted ? Theme.warningColor : Theme.textColor

    // A bit wider for a layout name
    implicitWidth: Theme.fontSizeNormal * (root.text !== "" ? 24 : 20)
    implicitHeight: Theme.fontSizeIcon + Theme.padding * 4
    radius: height / 2
    color: Theme.backgroundTransparentColor

    PanelShadow {
        radius: root.radius
    }

    TextMetrics {
        id: percentMetrics
        font: percent.font
        text: "100%"
    }

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: Theme.padding
        anchors.rightMargin: Theme.padding * 3
        spacing: Theme.spacing * 1.5

        // Icon badge, concentric with the capsule
        Rectangle {
            Layout.preferredWidth: root.height - Theme.padding * 2
            Layout.preferredHeight: Layout.preferredWidth
            radius: width / 2
            color: Qt.alpha(root.tone, 0.15)

            Behavior on color {
                enabled: !Theme.themeTransitioning
                ColorAnimation {
                    duration: Theme.animDurationShort
                }
            }

            Text {
                anchors.centerIn: parent
                text: root.icon
                font.family: Theme.fontIcon
                font.pixelSize: Theme.fontSizeIconSmall
                color: root.tone

                Behavior on color {
                    enabled: !Theme.themeTransitioning
                    ColorAnimation {
                        duration: Theme.animDurationShort
                    }
                }
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: Theme.padding / 2

            Text {
                Layout.fillWidth: true
                visible: root.caption !== ""
                text: root.caption
                elide: Text.ElideRight
                font.family: Theme.font
                font.pixelSize: Theme.fontSizeSmall
                color: Theme.subtextColor
            }

            Text {
                Layout.fillWidth: true
                visible: root.text !== ""
                text: root.text
                elide: Text.ElideRight
                font.family: Theme.font
                font.pixelSize: Theme.fontSizeNormal
                font.weight: Font.DemiBold
                color: Theme.textColor
            }

            LevelBar {
                visible: root.text === ""
                Layout.fillWidth: true
                Layout.preferredHeight: Theme.padding
                value: root.value
                max: root.max
                tone: root.tone
            }
        }

        Text {
            id: percent

            Layout.preferredWidth: percentMetrics.advanceWidth
            text: root.text !== "" ? root.badge : Math.round(root.value * 100) + "%"
            horizontalAlignment: Text.AlignRight
            font.family: Theme.font
            font.pixelSize: Theme.fontSizeNormal
            font.weight: Font.DemiBold
            color: root.textTone

            Behavior on color {
                enabled: !Theme.themeTransitioning
                ColorAnimation {
                    duration: Theme.animDurationShort
                }
            }
        }
    }
}
