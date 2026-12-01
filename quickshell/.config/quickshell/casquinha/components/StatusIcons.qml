// System status: volume, network, Bluetooth, battery.
// Scroll on volume adjusts it; click mutes.

import QtQuick
import Quickshell.Services.Pipewire
import Quickshell.Services.UPower
import Quickshell.Networking
import Quickshell.Bluetooth
import qs.services

Item {
    id: root
    // Left click anywhere on the island opens quick settings.
    signal openRequested

    implicitWidth: row.implicitWidth
    implicitHeight: row.implicitHeight

    // Behind the icons: clicks not taken by an icon open quick settings.
    MouseArea {
        anchors.fill: parent
        anchors.margins: -6
        cursorShape: Qt.PointingHandCursor
        onClicked: root.openRequested()
    }

    Row {
        id: row
        anchors.centerIn: parent
        spacing: Theme.spacing + 2

        // ---- Volume ----
        readonly property var sink: Pipewire.defaultAudioSink
        PwObjectTracker {
            objects: [row.sink]
        }

        Item {
            id: volume
            anchors.verticalCenter: parent.verticalCenter
            implicitWidth: volRow.implicitWidth
            implicitHeight: volRow.implicitHeight
            readonly property real vol: row.sink?.audio?.volume ?? 0
            readonly property bool muted: row.sink?.audio?.muted ?? false

            Row {
                id: volRow
                spacing: 4

                Icon {
                    anchors.verticalCenter: parent.verticalCenter
                    text: volume.muted ? "volume_off" : volume.vol > 0.6 ? "volume_up" : volume.vol > 0.2 ? "volume_down" : "volume_mute"
                    color: volume.muted ? Theme.textMuted : Theme.text
                }
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: Math.round(volume.vol * 100) + "%"
                    color: Theme.text
                    font.family: Theme.fontText
                    font.pixelSize: Theme.fontSize - 1
                    font.features: {
                        "tnum": 1
                    }
                }
            }
            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                acceptedButtons: Qt.LeftButton | Qt.MiddleButton
                // Left: quick settings. Middle: mute. Wheel: volume.
                onClicked: mouse => {
                    if (mouse.button === Qt.MiddleButton) {
                        if (row.sink?.audio)
                            row.sink.audio.muted = !row.sink.audio.muted;
                    } else
                        root.openRequested();
                }
                onWheel: wheel => {
                    const a = row.sink?.audio;
                    if (!a)
                        return;
                    const step = wheel.angleDelta.y > 0 ? 0.05 : -0.05;
                    a.volume = Math.max(0, Math.min(1, a.volume + step));
                }
            }
        }

        // ---- Network ----
        Icon {
            anchors.verticalCenter: parent.verticalCenter
            readonly property var wifi: Networking.devices.values.find(d => d.type === DeviceType.Wifi && d.connected) ?? null
            readonly property var wired: Networking.devices.values.find(d => d.type === DeviceType.Wired && d.connected) ?? null
            readonly property var net: wifi?.networks?.values?.find(n => n.connected) ?? null
            readonly property real strength: {
                const s = net?.signalStrength ?? 0;
                return s > 1 ? s / 100 : s;
            }
            text: wired ? "lan" : !wifi ? "signal_wifi_off" : strength > 0.75 ? "signal_wifi_4_bar" : strength > 0.5 ? "network_wifi_3_bar" : strength > 0.25 ? "network_wifi_2_bar" : "network_wifi_1_bar"
            color: (wifi || wired) ? Theme.text : Theme.textMuted
        }

        // ---- Bluetooth ----
        Icon {
            anchors.verticalCenter: parent.verticalCenter
            readonly property var adapter: Bluetooth.defaultAdapter
            readonly property bool anyConnected: Bluetooth.devices.values.some(d => d.connected)
            visible: adapter !== null
            text: !adapter?.enabled ? "bluetooth_disabled" : anyConnected ? "bluetooth_connected" : "bluetooth"
            color: anyConnected ? Theme.primary : adapter?.enabled ? Theme.text : Theme.textMuted
        }

        // ---- Battery ----
        Row {
            spacing: 2
            anchors.verticalCenter: parent.verticalCenter
            readonly property var dev: UPower.displayDevice
            readonly property real pct: dev?.percentage ?? 0
            readonly property bool charging: dev?.state === UPowerDeviceState.Charging || dev?.state === UPowerDeviceState.FullyCharged
            visible: dev?.isLaptopBattery ?? false

            Icon {
                anchors.verticalCenter: parent.verticalCenter
                text: parent.charging ? "battery_charging_full" : parent.pct > 0.9 ? "battery_full" : parent.pct > 0.6 ? "battery_5_bar" : parent.pct > 0.35 ? "battery_3_bar" : parent.pct > 0.15 ? "battery_2_bar" : "battery_alert"
                color: !parent.charging && parent.pct <= 0.15 ? Theme.error : Theme.text
            }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: Math.round(parent.pct * 100) + "%"
                color: Theme.text
                font.family: Theme.fontText
                font.pixelSize: Theme.fontSize - 1
                font.features: {
                    "tnum": 1
                }
            }
        }
    }
}
