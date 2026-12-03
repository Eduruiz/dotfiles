// Settings › Notifications & OSD: popup timing, and the volume/brightness
// on-screen display (style, where, how long, what triggers it).

pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.services
import qs.components

ColumnLayout {
    id: root

    spacing: 24

    readonly property var osdStyles: [
        {
            key: "attached",
            label: "Attached"
        },
        {
            key: "pill",
            label: "Pill"
        },
        {
            key: "vertical",
            label: "Vertical"
        },
        {
            key: "card",
            label: "Card"
        }
    ]
    readonly property var positionLabels: ({
            bar: "Below the bar",
            opposite: "Screen bottom",
            bottom: "Bottom",
            top: "Top",
            right: "Right",
            left: "Left",
            center: "Center"
        })
    readonly property var positions: OsdService.positions[OsdService.style] ?? []

    // Shows the OSD so a change can be seen
    function preview(): void {
        OsdService.show("volume");
    }

    SettingsSection {
        title: "Notifications"

        SettingsRow {
            title: "Popup duration"
            description: "How long a popup stays on screen (the notification stays in the center)"
            SettingsSlider {
                width: 300
                from: 2
                to: 20
                value: Theme.notifTimeout / 1000
                format: v => `${v} s`
                onMoved: v => Settings.set("notifications.timeout", v * 1000)
            }
        }
        SettingsRow {
            title: "Popups at once"
            description: "Older ones go away when there's no room"
            SettingsSlider {
                width: 300
                from: 1
                to: 8
                value: Theme.notifMaxPopups
                onMoved: v => Settings.set("notifications.maxPopups", v)
            }
        }
        SettingsRow {
            title: "Do not disturb"
            description: "Popups stay silent; notifications still go to the center (D in it)"
            QsSwitch {
                checked: NotificationService.dndEnabled
                onToggled: NotificationService.toggleDnd()
            }
        }
        SettingsRow {
            title: "Private while sharing the screen"
            description: "Popups on a shared screen show only the app; a shared window doesn't show them anyway"
            QsSwitch {
                checked: ScreenShareService.privatePopups
                onToggled: Settings.set("share.privatePopups", checked)
            }
        }
    }

    SettingsSection {
        title: "On-screen display"
        note: "Volume, brightness and microphone levels shown when they change"

        SettingsRow {
            title: "Style"
            SegmentedControl {
                width: 400
                options: root.osdStyles.map(s => ({
                            label: s.label
                        }))
                currentIndex: Math.max(0, root.osdStyles.findIndex(s => s.key === OsdService.style))
                onSelected: i => {
                    Settings.set("osd.style", root.osdStyles[i].key);
                    root.preview();
                }
            }
        }
        SettingsRow {
            title: "Position"
            SegmentedControl {
                width: 300
                options: root.positions.map(p => ({
                            label: root.positionLabels[p] ?? p
                        }))
                currentIndex: Math.max(0, root.positions.indexOf(OsdService.position))
                onSelected: i => {
                    Settings.set("osd.position", root.positions[i]);
                    root.preview();
                }
            }
        }
        SettingsRow {
            title: "Duration"
            SettingsSlider {
                width: 300
                from: 0.5
                to: 5
                stepSize: 0.25
                value: Theme.osdTimeout / 1000
                format: v => `${v.toFixed(2).replace(/\.?0+$/, "")} s`
                onMoved: v => Settings.set("osd.timeout", Math.round(v * 1000))
            }
        }
        SettingsRow {
            title: "Show on"
            description: "Any change, or only when changed with the keyboard shortcuts"
            SegmentedControl {
                width: 300
                options: [
                    {
                        label: "Any change"
                    },
                    {
                        label: "Shortcuts"
                    }
                ]
                currentIndex: Theme.osdTrigger === "shortcuts" ? 1 : 0
                onSelected: i => Settings.set("osd.trigger", i === 1 ? "shortcuts" : "any")
            }
        }
        SettingsRow {
            title: "Microphone"
            description: "Also show the microphone level and mute"
            QsSwitch {
                checked: Theme.osdMic
                onToggled: Settings.set("osd.mic", checked)
            }
        }
        SettingsRow {
            title: "Output device"
            description: "Show the new device when the audio output changes"
            QsSwitch {
                checked: Theme.osdDevice
                onToggled: Settings.set("osd.device", checked)
            }
        }
        SettingsRow {
            title: "Preview"
            ActionButton {
                icon: "visibility"
                text: "Show the OSD"
                baseColor: Theme.surfaceHigh
                onClicked: root.preview()
            }
        }
    }
}
