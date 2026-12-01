// Ported from lyne-dots (https://github.com/caioax/lyne-dots, GPL-3.0), adapted for casquinha.
pragma ComponentBehavior: Bound
import QtQuick
import qs.services
import QtQuick.Layouts
import qs.components

// Square OSD card: a ring around the icon, the percentage and what it is
Rectangle {
    id: root

    property real value: 0
    // Level at the end of the scale (above 1: volume boost)
    property real max: 1
    property bool muted: false
    property string icon: ""
    property string label: ""
    // Short tag instead of the percentage (keyboard layout), full ring
    property string badge: ""

    readonly property color tone: muted ? Theme.mutedColor : Theme.accentColor
    readonly property bool boosted: value > 1.005
    readonly property color textTone: muted ? Theme.mutedColor : boosted ? Theme.warningColor : Theme.textColor

    implicitWidth: Theme.fontSizeNormal * 10
    implicitHeight: implicitWidth
    radius: Theme.radiusLarge
    color: Theme.backgroundTransparentColor

    PanelShadow {
        radius: root.radius
    }

    ColumnLayout {
        anchors.centerIn: parent
        spacing: Theme.padding

        ProgressRing {
            Layout.alignment: Qt.AlignHCenter
            Layout.preferredWidth: Theme.fontSizeIconLarge * 2.5
            Layout.preferredHeight: Layout.preferredWidth
            value: root.badge !== "" ? 100 : root.value / root.max * 100
            strokeWidth: Theme.padding
            color: root.boosted && !root.muted ? Theme.warningColor : root.tone
            trackColor: Theme.surface1Color

            Text {
                anchors.centerIn: parent
                text: root.icon
                font.family: Theme.fontIcon
                font.pixelSize: Theme.fontSizeIconLarge
                color: root.tone

                Behavior on color {
                    enabled: !Theme.themeTransitioning
                    ColorAnimation {
                        duration: Theme.animDurationShort
                    }
                }
            }
        }

        Text {
            Layout.alignment: Qt.AlignHCenter
            text: root.badge !== "" ? root.badge : Math.round(root.value * 100) + "%"
            font.family: Theme.font
            font.pixelSize: Theme.fontSizeLarge
            font.weight: Font.DemiBold
            color: root.textTone

            Behavior on color {
                enabled: !Theme.themeTransitioning
                ColorAnimation {
                    duration: Theme.animDurationShort
                }
            }
        }

        Text {
            Layout.alignment: Qt.AlignHCenter
            Layout.maximumWidth: root.width - Theme.padding * 4
            text: root.label
            elide: Text.ElideRight
            // Layout names take two lines
            wrapMode: Text.WordWrap
            maximumLineCount: root.badge !== "" ? 2 : 1
            horizontalAlignment: Text.AlignHCenter
            font.family: Theme.font
            font.pixelSize: Theme.fontSizeSmall
            color: Theme.subtextColor
        }
    }
}
