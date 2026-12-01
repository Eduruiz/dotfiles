// Ported from lyne-dots (https://github.com/caioax/lyne-dots, GPL-3.0), adapted for casquinha.
pragma ComponentBehavior: Bound
import QtQuick
import qs.services
import QtQuick.Layouts
import qs.components

// OSD capsule standing on a screen side: percentage on top, a level bar
// that fills upwards and the icon badge at the bottom
Rectangle {
    id: root

    property real value: 0
    // Level at the end of the scale (above 1: volume boost)
    property real max: 1
    property bool muted: false
    property string icon: ""
    // Short tag instead of the percentage (keyboard layout), full bar
    property string badge: ""

    readonly property color tone: muted ? Theme.mutedColor : Theme.accentColor
    readonly property bool boosted: value > 1.005
    readonly property color textTone: muted ? Theme.mutedColor : boosted ? Theme.warningColor : Theme.textColor

    implicitWidth: Theme.fontSizeIcon + Theme.padding * 4
    implicitHeight: Theme.fontSizeNormal * 14
    radius: width / 2
    color: Theme.backgroundTransparentColor

    PanelShadow {
        radius: root.radius
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.topMargin: Theme.padding * 3
        anchors.bottomMargin: Theme.padding
        spacing: Theme.spacing * 1.5

        Text {
            Layout.alignment: Qt.AlignHCenter
            text: root.badge !== "" ? root.badge : Math.round(root.value * 100)
            font.family: Theme.font
            font.pixelSize: Theme.fontSizeSmall
            font.weight: Font.DemiBold
            color: root.textTone

            Behavior on color {
                enabled: !Theme.themeTransitioning
                ColorAnimation {
                    duration: Theme.animDurationShort
                }
            }
        }

        LevelBar {
            Layout.alignment: Qt.AlignHCenter
            Layout.fillHeight: true
            Layout.preferredWidth: Theme.padding
            vertical: true
            value: root.badge !== "" ? 1 : root.value
            max: root.badge !== "" ? 1 : root.max
            tone: root.tone
        }

        // Icon badge, concentric with the capsule
        Rectangle {
            Layout.alignment: Qt.AlignHCenter
            Layout.preferredWidth: root.width - Theme.padding * 2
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
    }
}
