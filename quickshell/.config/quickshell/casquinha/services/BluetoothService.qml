// Ported from lyne-dots (https://github.com/caioax/lyne-dots, GPL-3.0), adapted for casquinha.
pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Bluetooth

Singleton {
    id: root

    // Gets the system's default adapter. Can be null if there is no bluetooth.
    property var adapter: Bluetooth?.defaultAdapter

    // Reactive properties (return false if there is no adapter)
    readonly property bool isPowered: (adapter && adapter.enabled) === true
    readonly property bool isDiscovering: (adapter && adapter.discovering) === true

    // Property to know if we are visible to others (useful for the UI)
    readonly property bool isDiscoverable: (adapter && adapter.discoverable) === true

    // casquinha: favorite devices (by address), listed first. Persisted in
    // ~/.config/casquinha/settings.json under bluetooth.favorites.
    readonly property var favorites: Settings.get("bluetooth.favorites", [])

    function isFavorite(device): bool {
        return !!device && root.favorites.includes(device.address);
    }

    function toggleFavorite(device): void {
        if (!device)
            return;
        const list = root.favorites.slice();
        const i = list.indexOf(device.address);
        if (i >= 0)
            list.splice(i, 1);
        else
            list.push(device.address);
        Settings.set("bluetooth.favorites", list);
    }

    // Icon for the current bluetooth status
    readonly property string systemIcon: {
        if (!isPowered)
            return "bluetooth_disabled";

        if (devicesList.some(dev => dev.connected))
            return "bluetooth_connected";

        return "bluetooth";
    }

    // List of connected devices only
    readonly property var connectedDevices: {
        return devicesList.filter(dev => dev.connected);
    }

    // Count (For use in the UI)
    readonly property int connectedDevicesCount: connectedDevices.length

    // Smart text (For the Dashboard sublabel)
    readonly property string statusText: {
        if (!isPowered)
            return "Off";

        const count = connectedDevices.length;

        if (count === 0)
            return "On";

        if (count === 1)
            return deviceName(connectedDevices[0]);

        // If there is more than 1, return the count
        return count + " devices";
    }

    // The smart device list
    readonly property var devicesList: {
        if (!adapter || !adapter.devices)
            return [];

        // Quickshell's 'values' is not a pure JS Array, so we convert it
        // to ensure that .sort() works without errors.
        let list = Array.from(adapter.devices.values);

        // Sorting function
        return list.sort((a, b) => {
            // Connected devices appear first at the top
            if (a.connected && !b.connected)
                return -1;
            if (!a.connected && b.connected)
                return 1;

            // Known devices (Paired or Trusted) appear before new ones
            const aKnown = a.paired || a.trusted;
            const bKnown = b.paired || b.trusted;
            if (aKnown && !bKnown)
                return -1;
            if (!aKnown && bKnown)
                return 1;

            // Finally, alphabetical order by name
            const nameA = root.deviceName(a).toLowerCase();
            const nameB = root.deviceName(b).toLowerCase();
            return nameA.localeCompare(nameB);
        });
    }

    // --- ACTIONS ---

    // Toggle Power (On/Off). Off is an rfkill block: systemd-rfkill restores
    // it at boot, while BlueZ powers every adapter on when it starts
    // (AutoEnable), so a plain power off didn't survive a reboot
    // casquinha: power off through BlueZ instead of `rfkill block`. On ThinkPads
    // the rfkill block also flips tpacpi_bluetooth_sw and hci0 disappears, so
    // there was no adapter left to turn back on. Turning on still unblocks
    // rfkill first (covers a block made elsewhere) and works with no adapter.
    function togglePower() {
        if (adapter && adapter.enabled) {
            adapter.enabled = false;
            return;
        }
        if (!adapter || adapter.state === BluetoothAdapterState.Blocked) {
            _powerOnPending = true;
            Quickshell.execDetached(["rfkill", "unblock", "bluetooth"]);
            return;
        }
        adapter.enabled = true;
    }

    // The adapter (re)appeared after an unblock: power it on.
    onAdapterChanged: {
        if (_powerOnPending && adapter && adapter.state !== BluetoothAdapterState.Blocked) {
            _powerOnPending = false;
            if (!adapter.enabled)
                adapter.enabled = true;
        }
    }

    // Unblocked: power the adapter on (BlueZ may leave it off)
    property bool _powerOnPending: false

    Connections {
        target: root.adapter
        enabled: root._powerOnPending

        function onStateChanged() {
            if (root.adapter.state === BluetoothAdapterState.Blocked)
                return;
            root._powerOnPending = false;
            if (!root.adapter.enabled)
                root.adapter.enabled = true;
        }
    }

    // Toggle Search (Scan)
    function toggleScan() {
        if (!adapter)
            return;

        if (adapter.discovering) {
            // If the user clicked to stop manually
            adapter.discovering = false;
            scanTimer.stop();
        } else {
            // If the user clicked to start
            adapter.discovering = true;
            scanTimer.restart();
        }
    }

    // Timer to automatically stop the Scan
    Timer {
        id: scanTimer
        interval: 10000 // 10 Seconds
        repeat: false
        onTriggered: {
            if (root.adapter && root.adapter.discovering) {
                root.adapter.discovering = false;
            }
        }
    }

    // Connect/Disconnect
    function toggleConnection(device) {
        if (!device)
            return;

        if (device.connected) {
            device.disconnect();
            return;
        }

        if (device.state === BluetoothDeviceState.Connecting) {
            console.log("Please wait, device is already connecting...");
        }

        // Try to mark as trusted before connecting.
        // Vital for headphones on Linux without a visual PIN agent.
        try {
            device.trusted = true;
        } catch (e) {
            console.warn("Could not set trusted automatically." + e);
        }

        if (!device.paired) {
            try {
                device.pair();
            } catch (e) {
                console.error("Error pairing: " + e);
            }
            return;
        }

        device.connect();
    }

    // Make visible/invisible to other devices
    function toggleDiscoverable() {
        adapter.discoverable = !adapter.discoverable;
    }

    // Function to check if the device is trying to connect
    function getIsConnecting(device) {
        return device.state === BluetoothDeviceState.Connecting;
    }

    // Forget device
    function forgetDevice(device) {
        if (device) {
            device.forget();
        }
    }

    // Device kind from the BlueZ icon property or, failing that, its name
    function deviceKind(device): var {
        const iconProp = (device?.icon || "").toLowerCase();
        const name = (device?.name || device?.deviceName || "").toLowerCase();
        const has = keys => keys.some(k => iconProp.includes(k) || name.includes(k));

        if (has(["headset", "headphone", "audio", "airpod", "buds", "wh-", "wf-", "jbl", "soundcore", "speaker"]))
            return {
                "icon": "headphones",
                "label": "Audio"
            };
        if (has(["mouse"]))
            return {
                "icon": "mouse",
                "label": "Mouse"
            };
        if (has(["keyboard"]))
            return {
                "icon": "keyboard",
                "label": "Keyboard"
            };
        if (has(["phone", "android", "iphone", "redmi", "galaxy", "pixel"]))
            return {
                "icon": "smartphone",
                "label": "Phone"
            };
        if (has(["gamepad", "joystick", "controller"]))
            return {
                "icon": "sports_esports",
                "label": "Controller"
            };
        if (has(["computer", "laptop"]))
            return {
                "icon": "laptop",
                "label": "Computer"
            };
        if (has(["tv"]))
            return {
                "icon": "tv",
                "label": "TV"
            };
        return {
            "icon": "bluetooth",
            "label": "Device"
        };
    }

    function getDeviceIcon(device) {
        return deviceKind(device).icon;
    }

    function deviceName(device): string {
        return device?.name || device?.deviceName || device?.address || "Unknown";
    }

    function isKnown(device): bool {
        return device.paired || device.trusted;
    }
}
