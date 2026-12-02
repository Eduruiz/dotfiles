// Settings › System: sound, brightness, power menu and updates.

pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.services
import qs.components

ColumnLayout {
    id: root

    spacing: 24

    SettingsSection {
        title: "Sound and brightness"

        SettingsRow {
            title: "Maximum volume"
            description: "Above 100% the sound is amplified and may distort"
            SettingsSlider {
                width: 300
                from: 100
                to: 200
                stepSize: 10
                value: Math.round(Theme.audioMaxVolume * 100)
                format: v => `${v}%`
                onMoved: v => Settings.set("audio.maxVolume", v)
            }
        }
        SettingsRow {
            title: "Brightness step"
            description: "How much the brightness keys change it"
            SettingsSlider {
                width: 300
                from: 1
                to: 20
                value: Math.round(Theme.brightnessStep * 100)
                format: v => `${v}%`
                onMoved: v => Settings.set("brightness.step", v)
            }
        }
        SettingsRow {
            title: "External monitors (DDC)"
            description: "Control the brightness of monitors that support it (ddcutil)"
            QsSwitch {
                checked: Theme.brightnessDdc
                onToggled: Settings.set("brightness.ddc", checked)
            }
        }
    }

    SettingsSection {
        title: "Power menu"

        SettingsRow {
            title: "Countdown"
            description: "Seconds to cancel before shutting down or rebooting (0: at once)"
            SettingsSlider {
                width: 300
                from: 0
                to: 10
                value: PowerService.countdownSeconds
                format: v => v === 0 ? "Off" : `${v} s`
                onMoved: v => Settings.set("power.countdown", v)
            }
        }
        SettingsRow {
            title: "Shown"
            description: "Entries in the power menu (ones the system can't do never show)"
            stacked: true
            ChipToggles {
                width: parent.width
                options: PowerService.availableActions.map(a => ({
                            key: a.id,
                            label: a.label
                        }))
                selected: PowerService.availableActions.map(a => a.id).filter(id => !PowerService.hiddenActions.includes(id))
                onToggledKey: k => {
                    const hidden = PowerService.hiddenActions;
                    Settings.set("power.hiddenActions", hidden.includes(k) ? hidden.filter(x => x !== k) : hidden.concat([k]));
                }
            }
        }
    }

    SettingsSection {
        title: "Updates"

        SettingsRow {
            title: "Recent packages"
            description: "Highlight packages released fewer than this many days ago, to wait on them"
            SettingsSlider {
                width: 300
                from: 0
                to: 30
                value: Settings.get("updates.freshDays", 7)
                format: v => v === 0 ? "Off" : `${v} days`
                onMoved: v => Settings.set("updates.freshDays", v)
            }
        }
        SettingsRow {
            title: "Check now"
            description: UpdateService.checking ? "Checking…" : UpdateService.total > 0 ? `${UpdateService.total} updates available (Super+U)` : "Up to date"
            ActionButton {
                icon: "refresh"
                text: "Check"
                baseColor: Theme.surfaceHigh
                onClicked: UpdateService.check()
            }
        }
    }
}
