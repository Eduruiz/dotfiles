// Ported from lyne-dots (https://github.com/caioax/lyne-dots, GPL-3.0), adapted for casquinha.
pragma ComponentBehavior: Bound
import QtQuick
import qs.services
import QtQuick.Controls

Switch {
    id: root

    implicitWidth: 46
    implicitHeight: 26

    indicator: Rectangle {
        implicitWidth: root.implicitWidth
        implicitHeight: root.implicitHeight
        radius: Theme.radiusLarge

        color: root.checked ? Theme.accentColor : Theme.surface2Color

        Behavior on color {
            enabled: !Theme.themeTransitioning
            ColorAnimation {
                duration: Theme.animDuration
            }
        }

        Rectangle {
            x: root.checked ? (parent.width - width - 4) : 4
            anchors.verticalCenter: parent.verticalCenter

            width: parent.height - 8
            height: parent.height - 8
            radius: width / 2

            color: root.checked ? Theme.textReverseColor : Theme.textColor

            Behavior on color {
                enabled: !Theme.themeTransitioning
                ColorAnimation {
                    duration: Theme.animDuration
                }
            }

            Behavior on x {
                NumberAnimation {
                    duration: Theme.animDuration
                    easing.type: Easing.OutExpo
                }
            }
        }
    }

    // Remove the default text so it doesn't interfere with the layout
    contentItem: Item {}

    // Keyboard: Space (built in) or Enter toggles
    Keys.onReturnPressed: toggle(), toggled()
    Keys.onEnterPressed: toggle(), toggled()
    FocusRing {
        shown: root.activeFocus
        baseRadius: Theme.radiusLarge
    }
}
