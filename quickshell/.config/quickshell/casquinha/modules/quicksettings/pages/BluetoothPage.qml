// Ported from lyne-dots (https://github.com/caioax/lyne-dots, GPL-3.0), adapted for casquinha.
pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import qs.services
import qs.components

Item {
    id: root

    // Height the page may use; the list of found devices scrolls within what's left
    property real availableHeight: 0

    signal backRequested

    readonly property var devices: BluetoothService.devicesList
    readonly property var connected: devices.filter(d => d.connected)
    // casquinha: favorites first, then by name.
    readonly property var known: devices.filter(d => !d.connected && BluetoothService.isKnown(d)).sort((a, b) => {
        const fa = BluetoothService.isFavorite(a), fb = BluetoothService.isFavorite(b);
        if (fa !== fb)
            return fa ? -1 : 1;
        return BluetoothService.deviceName(a).localeCompare(BluetoothService.deviceName(b));
    })
    readonly property var found: devices.filter(d => !d.connected && !BluetoothService.isKnown(d))
    readonly property int rowHeight: Theme.fontSizeIconSmall * 2 + Theme.padding * 2

    Layout.fillWidth: true
    implicitHeight: main.implicitHeight

    // Look for devices while the page is open
    function startScan(): void {
        if (visible && BluetoothService.isPowered && !BluetoothService.isDiscovering)
            BluetoothService.toggleScan();
    }
    onVisibleChanged: startScan()
    // The window creates the page when it's shown
    Component.onCompleted: startScan()

    function status(device): string {
        if (device.pairing)
            return "Pairing…";
        if (BluetoothService.getIsConnecting(device))
            return "Connecting…";
        const kind = BluetoothService.deviceKind(device).label;
        if (device.connected)
            return "Connected · " + kind;
        return BluetoothService.isKnown(device) ? ("Paired · " + (kind)) : kind;
    }

    ColumnLayout {
        id: main

        anchors.left: parent.left
        anchors.right: parent.right
        spacing: Theme.spacing

        // Everything above the found list, measured to size that list
        ColumnLayout {
            id: top

            Layout.fillWidth: true
            spacing: Theme.spacing

            PageHeader {
                id: header
                Layout.bottomMargin: Theme.padding
                icon: BluetoothService.systemIcon
                title: "Bluetooth"
                subtitle: {
                    if (!BluetoothService.isPowered)
                        return "Off";
                    if (BluetoothService.isDiscoverable)
                        return ("Visible as " + (BluetoothService.adapter?.name ?? "this computer"));
                    if (root.connected.length > 0)
                        return BluetoothService.statusText;
                    return "Not connected";
                }
                onBackClicked: root.backRequested()

                RefreshButton {
                    visible: BluetoothService.isPowered
                    size: header.boxSize
                    loading: BluetoothService.isDiscovering
                    onClicked: BluetoothService.toggleScan()
                }

                // Visible to other devices
                ActionButton {
                    visible: BluetoothService.isPowered
                    size: header.boxSize
                    icon: BluetoothService.isDiscoverable ? "visibility" : "visibility_off"
                    iconSize: Theme.fontSizeLarge
                    baseColor: BluetoothService.isDiscoverable ? Theme.accentColor : Theme.surface1Color
                    hoverColor: BluetoothService.isDiscoverable ? Qt.lighter(Theme.accentColor, 1.1) : Theme.surface2Color
                    textColor: BluetoothService.isDiscoverable ? Theme.textReverseColor : Theme.textColor
                    onClicked: BluetoothService.toggleDiscoverable()
                }

                QsSwitch {
                    checked: BluetoothService.isPowered
                    onToggled: {
                        if (!BluetoothService.isPowered)
                            scanAfterPowerOn.restart();
                        BluetoothService.togglePower();
                    }
                }

                // The adapter needs a moment after powering on before it can scan
                Timer {
                    id: scanAfterPowerOn
                    interval: Theme.animDurationLong
                    onTriggered: {
                        if (!BluetoothService.isDiscovering)
                            BluetoothService.toggleScan();
                    }
                }
            }

            // ========== CONNECTED DEVICES ==========
            Repeater {
                model: BluetoothService.isPowered ? root.connected : []

                // Outlined so it stands out from the lists below; its
                // actions are in the ⋮ menu
                Rectangle {
                    id: connectedCard

                    required property var modelData
                    readonly property bool hasBattery: modelData.batteryAvailable

                    Layout.fillWidth: true
                    implicitHeight: connectedRow.implicitHeight + Theme.padding * 2
                    radius: Theme.radiusLarge
                    color: Theme.cardColor
                    border.width: 2
                    border.color: Qt.alpha(Theme.accentColor, 0.6)

                    DeviceRow {
                        id: connectedRow

                        anchors.fill: parent
                        anchors.leftMargin: Theme.padding * 2
                        anchors.rightMargin: Theme.padding * 2
                        anchors.topMargin: Theme.padding
                        anchors.bottomMargin: Theme.padding
                        icon: BluetoothService.getDeviceIcon(connectedCard.modelData)
                        // Battery ring when the device reports it, a faint full ring otherwise
                        ring: connectedCard.hasBattery ? connectedCard.modelData.battery * 100 : 0
                        ringColor: connectedCard.hasBattery && connectedCard.modelData.battery < 0.2 ? Theme.errorColor : Theme.accentColor
                        ringTrackColor: connectedCard.hasBattery ? Theme.surface2Color : Qt.alpha(Theme.accentColor, 0.3)
                        title: BluetoothService.deviceName(connectedCard.modelData)
                        subtitle: root.status(connectedCard.modelData)
                        trailing: connectedCard.hasBattery ? Math.round(connectedCard.modelData.battery * 100) + "%" : ""
                        onClicked: connectedCard.modelData.disconnect()
                        menuModel: [
                            {
                                text: "Disconnect",
                                icon: "bluetooth_disabled" // md-bluetooth_off
                                ,
                                action: "disconnect"
                            },
                            {
                                text: "Forget",
                                icon: "delete" // md-delete
                                ,
                                action: "forget",
                                color: Theme.errorColor
                            }
                        ]
                        onMenuAction: action => {
                            if (action === "disconnect")
                                connectedCard.modelData.disconnect();
                            else if (action === "forget")
                                BluetoothService.forgetDevice(connectedCard.modelData);
                        }
                    }
                }
            }

            // ========== PAIRED DEVICES ==========
            Card {
                visible: BluetoothService.isPowered && root.known.length > 0
                Layout.fillWidth: true

                CardHeader {
                    icon: "bluetooth"
                    title: "My devices"
                    subtitle: root.known.length + " paired"
                }

                Repeater {
                    model: root.known

                    DeviceRow {
                        required property var modelData

                        Layout.leftMargin: Theme.padding
                        Layout.rightMargin: Theme.padding
                        icon: BluetoothService.getDeviceIcon(modelData)
                        title: (BluetoothService.isFavorite(modelData) ? "★  " : "") + BluetoothService.deviceName(modelData)
                        subtitle: root.status(modelData)
                        connecting: modelData.pairing || BluetoothService.getIsConnecting(modelData)
                        menuModel: [
                            {
                                "text": "Connect",
                                "icon": "bluetooth_connected",
                                "action": "connect"
                            },
                            {
                                "text": BluetoothService.isFavorite(modelData) ? "Remove from favorites" : "Add to favorites",
                                "icon": "star",
                                "action": "favorite"
                            },
                            {
                                "text": "Forget",
                                "icon": "delete",
                                "action": "forget",
                                "color": Theme.errorColor
                            }
                        ]
                        onClicked: BluetoothService.toggleConnection(modelData)
                        onMenuAction: action => {
                            if (action === "favorite")
                                BluetoothService.toggleFavorite(modelData);
                            else if (action === "connect")
                                BluetoothService.toggleConnection(modelData);
                            else if (action === "forget")
                                BluetoothService.forgetDevice(modelData);
                        }
                    }
                }
            }
        }

        // ========== FOUND DEVICES ==========
        Card {
            id: foundCard

            visible: BluetoothService.isPowered
            Layout.fillWidth: true

            CardHeader {
                id: foundHeader
                icon: "bluetooth_searching"
                title: "Available"
                subtitle: BluetoothService.isDiscovering ? "Searching…" : (root.found.length + " found")
            }

            Flickable {
                id: list

                // Whatever the page has left, but always room for a few rows
                readonly property real maxHeight: Math.max(root.rowHeight * 3, root.availableHeight - top.implicitHeight - main.spacing - foundCard.padding * 2 - foundHeader.implicitHeight - foundCard.spacing)

                visible: root.found.length > 0
                Layout.fillWidth: true
                Layout.preferredHeight: Math.min(rows.implicitHeight, maxHeight)
                contentHeight: rows.implicitHeight
                boundsBehavior: Flickable.StopAtBounds
                clip: true

                ScrollBar.vertical: QsScrollBar {}

                Column {
                    id: rows

                    // Room for the hover highlight, which bleeds past the row
                    x: Theme.padding
                    width: list.width - Theme.padding * 2

                    Repeater {
                        model: root.found

                        DeviceRow {
                            required property var modelData

                            width: rows.width
                            icon: BluetoothService.getDeviceIcon(modelData)
                            title: BluetoothService.deviceName(modelData)
                            subtitle: root.status(modelData)
                            connecting: modelData.pairing || BluetoothService.getIsConnecting(modelData)
                            onClicked: BluetoothService.toggleConnection(modelData)
                        }
                    }
                }
            }

            Text {
                visible: root.found.length === 0
                Layout.fillWidth: true
                Layout.topMargin: Theme.spacing
                Layout.bottomMargin: Theme.spacing
                horizontalAlignment: Text.AlignHCenter
                text: BluetoothService.isDiscovering ? "Looking for devices…" : "Make sure the device is in pairing mode"
                font.family: Theme.font
                font.pixelSize: Theme.fontSizeSmall
                color: Theme.subtextColor
            }
        }

        // ========== BLUETOOTH OFF ==========
        Card {
            visible: !BluetoothService.isPowered
            Layout.fillWidth: true

            ColumnLayout {
                Layout.fillWidth: true
                Layout.topMargin: Theme.spacing * 2
                Layout.bottomMargin: Theme.spacing * 2
                spacing: Theme.spacing

                Rectangle {
                    Layout.alignment: Qt.AlignHCenter
                    implicitWidth: Theme.fontSizeIconLarge * 2
                    implicitHeight: implicitWidth
                    radius: width / 2
                    color: Theme.surface1Color

                    Text {
                        anchors.centerIn: parent
                        text: "bluetooth_disabled"
                        font.family: Theme.fontIcon
                        font.pixelSize: Theme.fontSizeIconLarge
                        color: Theme.subtextColor
                    }
                }

                Text {
                    Layout.fillWidth: true
                    horizontalAlignment: Text.AlignHCenter
                    text: "Bluetooth is off"
                    font.family: Theme.font
                    font.pixelSize: Theme.fontSizeNormal
                    font.bold: true
                    color: Theme.textColor
                }

                ActionButton {
                    Layout.alignment: Qt.AlignHCenter
                    size: header.boxSize
                    icon: "bluetooth"
                    text: "Turn on"
                    baseColor: Theme.accentColor
                    hoverColor: Qt.lighter(Theme.accentColor, 1.1)
                    textColor: Theme.textReverseColor
                    onClicked: {
                        scanAfterPowerOn.restart();
                        BluetoothService.togglePower();
                    }
                }
            }
        }
    }
}
