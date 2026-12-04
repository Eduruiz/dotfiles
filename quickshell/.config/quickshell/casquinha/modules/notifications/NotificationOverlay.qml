// Ported from lyne-dots (https://github.com/caioax/lyne-dots, GPL-3.0), adapted for casquinha.
pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import qs.services

// Popup stack at the top right of the focused monitor
Scope {
    id: scope

    property string popupScreen: ""
    readonly property bool anyPopups: NotificationService.activePopupCount > 0
    onAnyPopupsChanged: if (anyPopups)
        popupScreen = Hyprland.focusedMonitor?.name ?? ""
    Component.onCompleted: popupScreen = Hyprland.focusedMonitor?.name ?? ""

    Variants {
        model: Quickshell.screens

        PanelWindow {
            id: root

            readonly property bool hasPopups: NotificationService.activePopupCount > 0
            // Popup whose inline reply field was clicked (null when destroyed)
            property Item keyboardOwner: null
            // Exclusive takes the keyboard right away (OnDemand would only get it on
            // a second click); then OnDemand, so clicking another window takes it back
            property bool keyboardGrabbed: false
            onKeyboardOwnerChanged: keyboardGrabbed = false

            Timer {
                running: root.keyboardOwner !== null && !root.keyboardGrabbed
                interval: Theme.animDurationShort
                onTriggered: root.keyboardGrabbed = true
            }

            // casquinha: one window per monitor (moving a mapped window to another
            // screen crashes this Quickshell/Qt build). Popups stay on the monitor that
            // was focused when the first one appeared, until they're all gone.
            required property var modelData
            screen: modelData

            // Stays mapped a bit after the last popup so its exit animation can play
            visible: (hasPopups || lingerTimer.running) && modelData.name === scope.popupScreen
            onHasPopupsChanged: {
                if (!hasPopups)
                    lingerTimer.restart();
            }

            Timer {
                id: lingerTimer
                interval: Theme.animDurationLong
            }

            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.namespace: "casquinha-notifications"
            // Below what others reserve (the bar, Hyprland's config-error
            // banner) instead of a fixed bar offset
            WlrLayershell.exclusiveZone: 0
            // No keyboard by default so new popups never steal focus (that closed
            // bar menus and unfocused windows); only while a reply field is in use
            WlrLayershell.keyboardFocus: !keyboardOwner ? WlrKeyboardFocus.None : keyboardGrabbed ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.Exclusive

            anchors {
                top: true
                right: true
            }

            // Room for the cards' shadows: on the left, and above and on the right
            // as much as the gap to the screen edge (and the bar) allows. The
            // top margin counts from the reserved area, so it can go negative
            // to give the shadow room over the bar.
            readonly property real topRoom: Math.min(Theme.barOnBottom ? Theme.spacing : Theme.barReservedHeight + Theme.spacing, Theme.shadowPad)
            readonly property real rightRoom: Math.min(Theme.spacing, Theme.shadowPad)

            margins {
                top: Theme.spacing - root.topRoom
                right: Theme.spacing - root.rightRoom
            }

            implicitWidth: Theme.notifWidth + Theme.shadowPad + rightRoom
            implicitHeight: screen ? screen.height - Theme.barReservedHeight - Theme.spacing * 2 + topRoom : 0
            color: "transparent"

            // Only the cards take input; the rest of the column clicks through
            mask: Region {
                item: list.contentItem
            }

            ListView {
                id: list

                anchors.left: parent.left
                anchors.leftMargin: Theme.shadowPad
                anchors.right: parent.right
                anchors.rightMargin: root.rightRoom
                anchors.top: parent.top
                anchors.topMargin: root.topRoom
                height: Math.min(contentHeight, parent.height - root.topRoom)
                interactive: false

                model: ScriptModel {
                    values: [...NotificationService.popups]
                }

                delegate: NotificationPopup {
                    id: popup

                    width: list.width
                    privateMode: ScreenShareService.isPrivate(root.modelData.name)
                    onWantsKeyboardChanged: {
                        if (wantsKeyboard)
                            root.keyboardOwner = popup;
                        else if (root.keyboardOwner === popup)
                            root.keyboardOwner = null;
                    }
                }

                add: Transition {
                    NumberAnimation {
                        property: "x"
                        from: Theme.notifWidth
                        to: 0
                        duration: Theme.animDurationLong
                        easing.type: Easing.OutExpo
                    }
                }

                remove: Transition {
                    ParallelAnimation {
                        NumberAnimation {
                            property: "x"
                            to: Theme.notifWidth
                            duration: Theme.animDuration
                            easing.type: Easing.InQuad
                        }
                        NumberAnimation {
                            property: "opacity"
                            to: 0
                            duration: Theme.animDuration
                        }
                    }
                }
            }
        }
    }
}
