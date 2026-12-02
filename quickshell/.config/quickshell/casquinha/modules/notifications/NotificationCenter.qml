// Notification history popup under the bar's bell (one per bar).
// Shows while NotificationService.historyScreen names this bar's screen.
// Content is lyne-dots' NotificationHistory; the window is casquinha's own
// (lyne's QsPopupWindow depends on its window manager service).

import QtQuick
import Quickshell
import Quickshell.Hyprland
import qs.services
import qs.components

PopupWindow {
    id: popup

    property var barWindow
    property Item anchorItem
    property string screenName: ""

    readonly property bool shown: NotificationService.historyScreen !== "" && NotificationService.historyScreen === screenName
    readonly property int pad: Theme.shadowPad

    anchor.window: barWindow
    anchor.item: anchorItem
    anchor.edges: Edges.Bottom | Edges.Right
    anchor.gravity: Edges.Bottom | Edges.Left
    anchor.margins.top: 2

    // Stays mapped until the exit animation finishes.
    visible: shown || card.opacity > 0.01
    implicitWidth: Theme.notifWidth + 60 + pad * 2
    implicitHeight: card.height + pad * 2
    color: "transparent"

    HyprlandFocusGrab {
        windows: [popup]
        active: popup.shown
        onCleared: NotificationService.closeHistory()
    }

    Rectangle {
        id: card
        x: popup.pad
        y: popup.pad + (popup.shown ? 0 : -12)
        width: popup.implicitWidth - popup.pad * 2
        height: history.implicitHeight + 32
        radius: 22
        color: Theme.background
        border.color: Theme.outline
        border.width: 1

        opacity: popup.shown ? 1 : 0
        scale: popup.shown ? 1 : 0.95
        transformOrigin: Item.TopRight
        Behavior on opacity {
            NumberAnimation {
                duration: 180
            }
        }
        Behavior on scale {
            NumberAnimation {
                duration: 260
                easing.type: Easing.OutBack
            }
        }
        Behavior on y {
            NumberAnimation {
                duration: 240
                easing.type: Easing.OutCubic
            }
        }

        PanelShadow {
            radius: card.radius
        }

        NotificationHistory {
            id: history
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.margins: 16
            availableHeight: (popup.barWindow?.screen?.height ?? 1080) * 0.75
            onCloseWindow: NotificationService.closeHistory()
            focus: popup.shown
        }

        Connections {
            target: popup
            function onShownChanged() {
                if (popup.shown) {
                    history.resetSelection();
                    history.forceActiveFocus();
                }
            }
        }
    }
}
