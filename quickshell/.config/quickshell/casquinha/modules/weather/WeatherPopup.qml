// Weather forecast popup (opens from the bar's clock island).
// Content: WeatherPanel (ported from lyne-dots). Keyboard: Esc closes, R refreshes.

pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Hyprland
import qs.services

PopupWindow {
    id: popup

    property bool open: false
    property var barWindow
    property Item anchorItem

    readonly property bool shown: open
    readonly property int shadowPad: 14
    readonly property int cardWidth: 680

    anchor.window: barWindow
    anchor.item: anchorItem
    anchor.edges: Edges.Bottom
    anchor.gravity: Edges.Bottom
    anchor.margins.top: 2

    visible: shown || card.opacity > 0.01
    implicitWidth: cardWidth + shadowPad * 2
    implicitHeight: card.implicitHeight + shadowPad * 2
    color: "transparent"

    HyprlandFocusGrab {
        windows: [popup]
        active: popup.shown
        onCleared: WeatherService.popupOn = ""
    }

    Rectangle {
        id: card
        x: popup.shadowPad
        y: popup.shadowPad + (popup.shown ? 0 : -14)
        Behavior on y {
            NumberAnimation {
                duration: 260
                easing.type: Easing.OutCubic
            }
        }
        width: popup.cardWidth
        implicitHeight: panel.implicitHeight + 24
        height: implicitHeight
        radius: 22
        color: Theme.background
        border.color: Qt.alpha(Theme.primary, 0.25)
        border.width: 1

        opacity: popup.shown ? 1 : 0
        scale: popup.shown ? 1 : 0.94
        transformOrigin: Item.Top
        Behavior on opacity {
            NumberAnimation {
                duration: 200
            }
        }
        Behavior on scale {
            NumberAnimation {
                duration: 280
                easing.type: Easing.OutBack
            }
        }

        focus: popup.shown
        Keys.onPressed: event => {
            if (event.key === Qt.Key_Escape) {
                WeatherService.popupOn = "";
                event.accepted = true;
            } else if (event.key === Qt.Key_R) {
                WeatherService.refresh(true);
                event.accepted = true;
            }
        }

        WeatherPanel {
            id: panel
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.margins: 12
            active: popup.shown
        }
    }
}
