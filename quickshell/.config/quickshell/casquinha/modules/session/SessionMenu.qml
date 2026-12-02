// Session menu (Ctrl+Alt+Delete): lock, suspend, log out, reboot, shut down…
// Keyboard first: ←/→ or Tab move, Enter runs the selected action, each
// action's letter runs it directly (P, R, E, S, L…), Esc cancels a countdown
// or closes. Destructive actions count down; pressing again confirms now.
// Logic is lyne-dots' PowerService (GPL-3.0); this overlay is casquinha's.

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Services.UPower
import qs.services
import qs.components

Scope {
    Variants {
        model: Quickshell.screens

        PanelWindow {
            id: win
            required property var modelData
            // One window per monitor (moving a mapped layer surface to another screen
            // crashed in QWindow::setScreen); only the focused monitor's one shows.
            screen: modelData

            readonly property bool shown: PowerService.open && PowerService.screen === modelData.name
            readonly property bool counting: PowerService.pendingId !== ""

            anchors {
                top: true
                bottom: true
                left: true
                right: true
            }
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.namespace: "casquinha-session"
            WlrLayershell.keyboardFocus: shown ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
            color: "transparent"
            // Always mapped; transparent and click-through while closed.
            visible: true
            mask: shown ? null : passThrough
            Region {
                id: passThrough
            }

            onShownChanged: if (shown)
                keys.forceActiveFocus()

            function toneColor(tone) {
                return tone === "error" ? Theme.error : tone === "warning" ? Theme.warningColor : Theme.primary;
            }

            // Keyboard handling
            Item {
                id: keys
                focus: true
                Keys.onPressed: event => {
                    if (!win.shown)
                        return;
                    const k = event.key;
                    if (k === Qt.Key_Escape) {
                        if (win.counting)
                            PowerService.cancel();
                        else
                            PowerService.hide();
                    } else if (k === Qt.Key_Left || k === Qt.Key_Backtab) {
                        // (h/l are not used for moving: H and L are action letters.)
                        PowerService.move(-1);
                    } else if (k === Qt.Key_Right || k === Qt.Key_Tab) {
                        PowerService.move(1);
                    } else if (k === Qt.Key_Return || k === Qt.Key_Enter || k === Qt.Key_Space) {
                        PowerService.request(PowerService.selectedId);
                    } else {
                        // Action letters (P, R, E, S, L, H, U)
                        const letter = event.text.toUpperCase();
                        const action = PowerService.actions.find(a => a.key === letter);
                        if (action)
                            PowerService.request(action.id);
                        else
                            return;
                    }
                    event.accepted = true;
                }
            }

            // Dimmed backdrop; click closes (or cancels a countdown).
            Rectangle {
                anchors.fill: parent
                color: "black"
                opacity: win.shown ? 0.55 : 0
                Behavior on opacity {
                    NumberAnimation {
                        duration: 200
                    }
                }
                MouseArea {
                    anchors.fill: parent
                    onClicked: win.counting ? PowerService.cancel() : PowerService.hide()
                }
            }

            ColumnLayout {
                id: content
                anchors.centerIn: parent
                spacing: 28
                opacity: win.shown ? 1 : 0
                scale: win.shown ? 1 : 0.96
                Behavior on opacity {
                    NumberAnimation {
                        duration: 180
                        easing.type: Easing.OutCubic
                    }
                }
                Behavior on scale {
                    NumberAnimation {
                        duration: 240
                        easing.type: Easing.OutCubic
                    }
                }

                // Header: user@host · uptime · battery
                Column {
                    Layout.alignment: Qt.AlignHCenter
                    spacing: 4
                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: PowerService.user + (PowerService.host ? "@" + PowerService.host : "")
                        color: Theme.text
                        font.family: Theme.fontText
                        font.pixelSize: Theme.fontSize + 8
                        font.weight: Font.DemiBold
                    }
                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: [PowerService.uptime ? I18n.tr("up %1", PowerService.uptime) : "", (UPower.displayDevice?.isLaptopBattery ?? false) ? I18n.tr("battery %1%", Math.round(UPower.displayDevice.percentage * 100)) : ""].filter(x => x).join("  ·  ")
                        color: Theme.textMuted
                        font.family: Theme.fontText
                        font.pixelSize: Theme.fontSize - 1
                    }
                }

                // Actions
                Row {
                    Layout.alignment: Qt.AlignHCenter
                    spacing: 16

                    Repeater {
                        model: PowerService.actions

                        Item {
                            id: tile
                            required property var modelData
                            readonly property bool selected: PowerService.selectedId === modelData.id
                            readonly property bool pending: PowerService.pendingId === modelData.id
                            readonly property color tone: win.toneColor(modelData.tone)
                            width: 112
                            height: 132

                            Rectangle {
                                id: bg
                                anchors.fill: parent
                                radius: 28
                                color: tile.selected ? Qt.alpha(tile.tone, 0.22) : mouse.containsMouse ? Theme.surfaceHigh : Theme.surface
                                border.color: tile.selected ? tile.tone : "transparent"
                                border.width: 2
                                scale: tile.selected ? 1.04 : 1
                                Behavior on scale {
                                    NumberAnimation {
                                        duration: 140
                                        easing.type: Easing.OutCubic
                                    }
                                }
                                Behavior on color {
                                    ColorAnimation {
                                        duration: 140
                                    }
                                }
                            }

                            // Countdown ring around the icon
                            ProgressRing {
                                anchors.horizontalCenter: parent.horizontalCenter
                                y: 18
                                width: 60
                                height: 60
                                visible: tile.pending
                                value: PowerService.pendingProgress * 100
                                animated: false
                                color: tile.tone
                            }

                            Icon {
                                anchors.horizontalCenter: parent.horizontalCenter
                                y: 30
                                text: tile.modelData.glyph
                                size: 36
                                filled: tile.selected
                                color: tile.selected ? tile.tone : Theme.text
                            }

                            Text {
                                anchors.horizontalCenter: parent.horizontalCenter
                                y: 86
                                text: tile.modelData.label
                                color: Theme.text
                                font.family: Theme.fontText
                                font.pixelSize: Theme.fontSize - 1
                                font.weight: tile.selected ? Font.DemiBold : Font.Normal
                            }

                            // Shortcut letter
                            Rectangle {
                                anchors.horizontalCenter: parent.horizontalCenter
                                y: 108
                                width: 20
                                height: 18
                                radius: 5
                                color: Qt.alpha(Theme.text, tile.selected ? 0.16 : 0.08)
                                Text {
                                    anchors.centerIn: parent
                                    text: tile.modelData.key
                                    color: Theme.textMuted
                                    font.family: Theme.fontMono
                                    font.pixelSize: 11
                                }
                            }

                            MouseArea {
                                id: mouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                // Follow the pointer only when it moves (a resting pointer
                                // under the menu must not steal the default selection).
                                property point last: Qt.point(-1, -1)
                                onPositionChanged: m => {
                                    const p = mapToItem(null, m.x, m.y);
                                    if (last.x >= 0 && (p.x !== last.x || p.y !== last.y))
                                        PowerService.selectedId = tile.modelData.id;
                                    last = p;
                                }
                                onClicked: PowerService.request(tile.modelData.id)
                            }
                        }
                    }
                }

                // Countdown / hints / blocking apps
                Text {
                    Layout.alignment: Qt.AlignHCenter
                    text: win.counting ? I18n.tr("%1 in %2s — press %3 again to do it now, Esc to cancel", PowerService.pendingAction?.progress ?? "", Math.ceil(PowerService.remaining / 1000), PowerService.pendingAction?.key ?? "") : I18n.tr("←/→ choose  ·  Enter or letter to run  ·  Esc close")
                    color: win.counting ? Theme.text : Theme.textMuted
                    font.family: Theme.fontText
                    font.pixelSize: Theme.fontSize - 2
                }

                Text {
                    Layout.alignment: Qt.AlignHCenter
                    Layout.maximumWidth: 640
                    visible: PowerService.inhibitors.length > 0
                    wrapMode: Text.Wrap
                    horizontalAlignment: Text.AlignHCenter
                    text: I18n.tr("Blocking: %1", PowerService.inhibitors.map(i => i.who + (i.why ? " (" + i.why + ")" : "")).join(", "))
                    color: Theme.warningColor
                    font.family: Theme.fontText
                    font.pixelSize: Theme.fontSize - 3
                }
            }
        }
    }
}
