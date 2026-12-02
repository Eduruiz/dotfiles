// Ported from lyne-dots (https://github.com/caioax/lyne-dots, GPL-3.0), adapted for casquinha.
pragma ComponentBehavior: Bound
import QtQuick
import qs.services
import QtQuick.Layouts

// Pill with mutually exclusive options ({ label, icon }); the selection
// indicator slides between them
Rectangle {
    id: root

    required property var options
    property int currentIndex: 0

    signal selected(int index)

    readonly property real segmentWidth: (width - Theme.padding) / Math.max(1, options.length)
    // Width the widest option needs (its label bold, as when selected), so
    // rows can make room for long labels (translations)
    readonly property real neededSegmentWidth: Math.ceil(Math.max(0, ...options.map(o => labelMetrics.advanceWidth(o.label) + ((o.icon ?? "") !== "" ? iconMetrics.advanceWidth(o.icon) + Theme.padding : 0))) + Theme.padding * 3)

    FontMetrics {
        id: labelMetrics

        font.family: Theme.font
        font.pixelSize: Theme.fontSizeSmall
        font.bold: true
    }

    FontMetrics {
        id: iconMetrics

        font.family: Theme.fontIcon
        font.pixelSize: Theme.fontSizeNormal
    }

    Layout.fillWidth: true
    implicitHeight: Theme.fontSizeIconSmall * 2

    // Keyboard: ←/→ (h/l) pick the option next to the current one
    activeFocusOnTab: visible
    Keys.onPressed: event => {
        const k = event.key;
        const step = (k === Qt.Key_Left || k === Qt.Key_H) ? -1 : (k === Qt.Key_Right || k === Qt.Key_L) ? 1 : 0;
        if (step === 0)
            return;
        const i = Math.max(0, Math.min(root.options.length - 1, root.currentIndex + step));
        if (i !== root.currentIndex)
            root.selected(i);
        event.accepted = true;
    }
    FocusRing {}
    radius: Theme.radiusLarge
    color: Theme.surface1Color

    // Selection indicator
    Rectangle {
        x: Theme.padding / 2 + root.currentIndex * root.segmentWidth
        y: Theme.padding / 2
        width: root.segmentWidth
        height: root.height - Theme.padding
        radius: Theme.radius
        color: Qt.alpha(Theme.accentColor, 0.3)

        Behavior on x {
            NumberAnimation {
                duration: Theme.animDuration
                easing.type: Easing.OutQuad
            }
        }
    }

    Row {
        anchors.fill: parent
        anchors.margins: Theme.padding / 2

        Repeater {
            model: root.options

            Item {
                id: segment

                required property var modelData
                required property int index
                readonly property bool active: index === root.currentIndex

                width: root.segmentWidth
                height: parent.height

                RowLayout {
                    anchors.centerIn: parent
                    spacing: Theme.padding

                    Text {
                        id: segmentIcon

                        visible: (segment.modelData.icon ?? "") !== ""
                        text: segment.modelData.icon ?? ""
                        font.family: Theme.fontIcon
                        font.pixelSize: Theme.fontSizeNormal
                        color: segment.active ? Theme.accentColor : Theme.subtextColor
                    }

                    // Long labels (translations) end in … instead of
                    // spilling into the next segment
                    Text {
                        Layout.maximumWidth: segment.width - Theme.padding * 2 - (segmentIcon.visible ? segmentIcon.implicitWidth + Theme.padding : 0)
                        text: segment.modelData.label
                        elide: Text.ElideRight
                        font.family: Theme.font
                        font.pixelSize: Theme.fontSizeSmall
                        font.bold: segment.active
                        color: segment.active ? Theme.accentColor : segmentMouse.containsMouse ? Theme.textColor : Theme.subtextColor

                        Behavior on color {
                            enabled: !Theme.themeTransitioning
                            ColorAnimation {
                                duration: Theme.animDurationShort
                            }
                        }
                    }
                }

                MouseArea {
                    id: segmentMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: segment.active ? Qt.ArrowCursor : Qt.PointingHandCursor
                    onClicked: {
                        if (!segment.active)
                            root.selected(segment.index);
                    }
                }
            }
        }
    }
}
