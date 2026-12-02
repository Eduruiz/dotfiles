// Updates panel popup (opens from the bar's updates icon or Super+U).
// Keyboard handling lives in UpdatesPanel.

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
    readonly property int cardWidth: 560

    anchor.window: barWindow
    anchor.item: anchorItem
    anchor.edges: Edges.Bottom
    anchor.gravity: Edges.Bottom
    anchor.margins.top: 2

    visible: shown || card.opacity > 0.01
    implicitWidth: cardWidth + shadowPad * 2
    // Fixed at the taller page: resizing the window on every frame of the
    // page animation made Hyprland redraw it and the slide stutter
    implicitHeight: panel.maxHeight + 32 + shadowPad * 2
    color: "transparent"

    HyprlandFocusGrab {
        windows: [popup]
        active: popup.shown
        onCleared: UpdateService.popupOn = ""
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
        implicitHeight: panel.implicitHeight + 32
        height: implicitHeight
        Behavior on implicitHeight {
            NumberAnimation {
                duration: 160
                easing.type: Easing.OutCubic
            }
        }
        radius: 24
        color: Theme.background
        border.color: Theme.outline
        border.width: 1
        clip: true

        opacity: popup.shown ? 1 : 0
        scale: popup.shown ? 1 : 0.96
        transformOrigin: Item.Top
        Behavior on opacity {
            NumberAnimation {
                duration: 160
                easing.type: Easing.OutCubic
            }
        }
        Behavior on scale {
            NumberAnimation {
                duration: 220
                easing.type: Easing.OutCubic
            }
        }

        UpdatesPanel {
            id: panel
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.margins: 16
            shown: popup.shown
            focus: popup.shown
        }
    }
}
