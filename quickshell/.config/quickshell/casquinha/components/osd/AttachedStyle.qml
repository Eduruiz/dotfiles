// Ported from lyne-dots (https://github.com/caioax/lyne-dots, GPL-3.0), adapted for casquinha.
pragma ComponentBehavior: Bound
import QtQuick
import qs.services
import QtQuick.Layouts
import qs.components

// OSD that slides out of the bar (or a screen edge) like the attached
// panels: flush with `edge`, fillets flowing into it. Animates itself
Item {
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
    // "top" | "bottom"
    property string edge: "top"
    property bool shown: false

    readonly property color tone: muted ? Theme.mutedColor : Theme.accentColor
    readonly property bool boosted: value > 1.005
    readonly property color textTone: muted ? Theme.mutedColor : boosted ? Theme.warningColor : Theme.textColor

    // Room on both sides for the fillets
    // A bit wider for a layout name
    implicitWidth: Theme.fontSizeNormal * (root.text !== "" ? 22 : 18) + Theme.radiusLarge * 2
    implicitHeight: 28 + Theme.padding * 4

    TextMetrics {
        id: percentMetrics
        font: percent.font
        text: "100%"
    }

    AttachedPanel {
        x: Theme.radiusLarge
        width: parent.width - Theme.radiusLarge * 2
        height: parent.height
        edges: [root.edge]
        shown: root.shown
        shadow: true

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: Theme.padding * 3
            anchors.rightMargin: Theme.padding * 3
            spacing: Theme.spacing * 1.5

            // casquinha: larger, filled Material icon (16px was unreadable).
            Text {
                text: root.icon
                font.family: Theme.fontIcon
                font.pixelSize: 28
                font.variableAxes: ({
                        "FILL": 1,
                        "opsz": 28
                    })
                renderType: Text.NativeRendering
                color: root.tone

                Behavior on color {
                    enabled: !Theme.themeTransitioning
                    ColorAnimation {
                        duration: Theme.animDurationShort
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
}
