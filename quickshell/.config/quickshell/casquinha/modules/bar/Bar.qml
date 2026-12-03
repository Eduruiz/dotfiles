// Top bar: one instance per monitor.
// Left: workspaces + media | Center: clock | Right: resources, tray, status.
// It slides down and fades in as the shell starts (after the wallpaper).

import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.services
import qs.components
import qs.modules.media
import qs.modules.notifications
import qs.modules.quicksettings
import qs.modules.weather
import qs.modules.updates

Variants {
    model: Quickshell.screens

    PanelWindow {
        id: bar
        required property var modelData
        screen: modelData

        anchors {
            top: true
            left: true
            right: true
        }
        implicitHeight: Theme.barHeight
        color: "transparent"
        // casquinha-* layers have Hyprland's animation off (rules.lua)
        WlrLayershell.namespace: "casquinha-bar"

        QuickSettingsPanel {
            screen: bar.modelData
            screenName: bar.modelData.name
        }

        NotificationCenter {
            barWindow: bar
            anchorItem: bell
            screenName: bar.modelData.name
        }

        WeatherPopup {
            open: WeatherService.popupOn === bar.modelData.name
            barWindow: bar
            anchorItem: clockIsland
        }

        UpdatesPopup {
            open: UpdateService.popupOn === bar.modelData.name
            barWindow: bar
            anchorItem: updatesButton
        }

        MediaPopup {
            id: mediaPopup
            open: MediaService.popupOn === bar.modelData.name
            barWindow: bar
            anchorItem: mediaIsland
        }

        Rectangle {
            id: content
            anchors.fill: parent
            color: Theme.background
            Behavior on color {
                ColorAnimation {
                    duration: Theme.colorAnimMs
                }
            }

            // Entrance: 0 → 1 once the bar is up, and again at each unlock
            // (hidden under the lock, so it comes in as the desktop shows)
            property real entered: 0
            opacity: entered
            transform: Translate {
                y: (content.entered - 1) * content.height
            }
            NumberAnimation {
                id: enter
                target: content
                property: "entered"
                to: 1
                duration: 450
                easing.type: Easing.OutCubic
            }
            Component.onCompleted: if (!LockService.locked)
                enter.start()
            Connections {
                target: LockService
                function onLockedChanged() {
                    enter.stop();
                    if (LockService.locked)
                        content.entered = 0;
                    else
                        enter.start();
                }
            }

            Row {
                anchors.left: parent.left
                anchors.leftMargin: 6
                anchors.verticalCenter: parent.verticalCenter
                spacing: 6

                BarIsland {
                    Workspaces {
                        anchors.verticalCenter: parent.verticalCenter
                        monitorName: bar.modelData.name
                    }
                }
                BarIsland {
                    id: mediaIsland
                    shown: media.active
                    Media {
                        id: media
                        anchors.verticalCenter: parent.verticalCenter
                        onToggled: MediaService.togglePopup(bar.modelData.name)
                    }
                }
            }

            BarIsland {
                id: clockIsland
                anchors.centerIn: parent
                Clock {
                    anchors.verticalCenter: parent.verticalCenter
                }
                WeatherButton {
                    anchors.verticalCenter: parent.verticalCenter
                    onToggled: WeatherService.togglePopup(bar.modelData.name)
                }
            }

            Row {
                anchors.right: parent.right
                anchors.rightMargin: 6
                anchors.verticalCenter: parent.verticalCenter
                spacing: 6

                BarIsland {
                    shown: ScreenShareService.sharing
                    ShareIndicator {
                        anchors.verticalCenter: parent.verticalCenter
                    }
                }
                BarIsland {
                    shown: RecordService.busy
                    RecordIndicator {
                        anchors.verticalCenter: parent.verticalCenter
                    }
                }
                BarIsland {
                    Resources {
                        anchors.verticalCenter: parent.verticalCenter
                    }
                }
                BarIsland {
                    shown: tray.hasItems
                    Tray {
                        id: tray
                        anchors.verticalCenter: parent.verticalCenter
                        barWindow: bar
                    }
                }
                BarIsland {
                    id: statusIsland
                    StatusIcons {
                        anchors.verticalCenter: parent.verticalCenter
                        onOpenRequested: ShellState.toggleQuickSettings(bar.modelData.name)
                    }
                    UpdatesButton {
                        id: updatesButton
                        anchors.verticalCenter: parent.verticalCenter
                        barWindow: bar
                    }
                    NotificationButton {
                        id: bell
                        anchors.verticalCenter: parent.verticalCenter
                        barWindow: bar
                    }
                }
            }
        }
    }
}
