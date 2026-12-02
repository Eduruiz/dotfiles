// Quick settings panel under the bar's status island (one per bar).
// Home: Wi-Fi / Bluetooth / Do not disturb / Mic tiles + volume and brightness
// sliders. Detail pages (Bluetooth, Wi-Fi, Wi-Fi password, Sound) are ported
// from lyne-dots (GPL-3.0).
//
// Smoothness: this is its own layer surface (namespace casquinha-quicksettings,
// no Hyprland layer animation), always mapped and with a FIXED size, so only the
// card animates inside it (resizing a surface every frame stutters). Pages are
// created once and kept alive; switching slides/fades between them.

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Services.UPower
import qs.services
import qs.components
import qs.modules.quicksettings.pages

PanelWindow {
    id: win

    property string screenName: ""

    readonly property bool shown: ShellState.quickSettingsScreen !== "" && ShellState.quickSettingsScreen === screenName
    readonly property int pad: Theme.shadowPad
    readonly property int cardWidth: 420
    readonly property real maxContentHeight: (screen?.height ?? 1080) * 0.75

    // "home" | "bluetooth" | "wifi" | "wifiPassword" | "sound"
    property string page: "home"
    property string passwordSsid: ""
    // Pages visited since opening stay alive (no re-creation when going back).
    property var visited: ({
            "home": true
        })

    function go(name) {
        if (!visited[name]) {
            const v = Object.assign({}, visited);
            v[name] = true;
            visited = v;
        }
        page = name;
    }

    onShownChanged: {
        if (shown)
            go(ShellState.quickSettingsPage || "home");
    }

    // ---------------------------------------------------------------- keyboard
    // Arrows/hjkl/Tab walk the focus chain of the current page (tiles,
    // sliders, buttons, device rows); each control takes Enter/Space itself
    // (sliders also ←/→). Esc goes back a page, or closes. On home: W Wi-Fi,
    // B Bluetooth, S Sound, D do not disturb, M microphone.

    readonly property var slots: [homeLoader, btLoader, wifiLoader, passLoader, soundLoader]
    readonly property Item currentPage: slots.find(x => x.name === page)?.item ?? null

    function inCurrentPage(item: Item): bool {
        for (let p = item; p; p = p.parent)
            if (p === currentPage)
                return true;
        return false;
    }

    // Next/previous focusable control inside the current page
    function moveFocus(forward: bool): void {
        let item = card.Window.activeFocusItem;
        if (!item || !inCurrentPage(item))
            item = currentPage;
        for (let i = 0; i < 200 && item; i++) {
            item = item.nextItemInFocusChain(forward);
            if (item && inCurrentPage(item) && item.visible && item.enabled) {
                item.forceActiveFocus(forward ? Qt.TabFocusReason : Qt.BacktabFocusReason);
                return;
            }
        }
    }

    // The page's first control, once the page is in place
    function focusFirst(): void {
        card.forceActiveFocus();
        moveFocus(true);
    }
    Timer {
        id: focusTimer
        interval: 60
        onTriggered: win.focusFirst()
    }
    onPageChanged: if (shown)
        focusTimer.restart()
    Connections {
        target: win
        function onShownChanged() {
            if (win.shown)
                focusTimer.restart();
        }
    }

    function back(): void {
        if (page === "home")
            ShellState.quickSettingsScreen = "";
        else
            go(page === "wifiPassword" ? "wifi" : "home");
    }

    anchors {
        top: true
        right: true
    }
    margins.right: 6
    exclusionMode: ExclusionMode.Normal
    implicitWidth: cardWidth + pad * 2
    implicitHeight: maxContentHeight + 32 + pad * 2
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "casquinha-quicksettings"
    // Keyboard only while open (Wi-Fi password field).
    WlrLayershell.keyboardFocus: shown ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None

    // Always mapped; only the card takes input while open.
    visible: true
    mask: Region {
        item: win.shown ? card : null
    }

    HyprlandFocusGrab {
        windows: [win]
        active: win.shown
        onCleared: ShellState.quickSettingsScreen = ""
    }

    Rectangle {
        id: card

        // Keys the focused control didn't take land here
        Keys.onPressed: event => {
            switch (event.key) {
            case Qt.Key_Escape:
                win.back();
                break;
            case Qt.Key_Down:
            case Qt.Key_J:
            case Qt.Key_Right:
            case Qt.Key_L:
            case Qt.Key_Tab:
                win.moveFocus(true);
                break;
            case Qt.Key_Up:
            case Qt.Key_K:
            case Qt.Key_Left:
            case Qt.Key_H:
            case Qt.Key_Backtab:
                win.moveFocus(false);
                break;
            case Qt.Key_W:
                if (win.page !== "home")
                    return;
                win.go("wifi");
                break;
            case Qt.Key_B:
                if (win.page !== "home")
                    return;
                win.go("bluetooth");
                break;
            case Qt.Key_S:
                if (win.page !== "home")
                    return;
                win.go("sound");
                break;
            case Qt.Key_D:
                if (win.page !== "home")
                    return;
                NotificationService.toggleDnd();
                break;
            case Qt.Key_M:
                if (win.page !== "home")
                    return;
                AudioService.toggleSourceMute();
                break;
            default:
                return;
            }
            event.accepted = true;
        }

        x: win.pad
        y: win.pad + (win.shown ? 0 : -12)
        width: win.cardWidth
        height: Math.min(stack.currentHeight, win.maxContentHeight) + 32
        radius: 24
        color: Theme.background
        border.color: Theme.outline
        border.width: 1
        clip: true

        opacity: win.shown ? 1 : 0
        scale: win.shown ? 1 : 0.96
        transformOrigin: Item.TopRight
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
        Behavior on y {
            NumberAnimation {
                duration: 220
                easing.type: Easing.OutCubic
            }
        }
        Behavior on height {
            NumberAnimation {
                duration: 220
                easing.type: Easing.OutCubic
            }
        }

        Item {
            id: stack
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.margins: 16
            height: currentHeight
            readonly property real currentHeight: {
                const l = [homeLoader, btLoader, wifiLoader, passLoader, soundLoader].find(x => x.name === win.page);
                return l?.item?.implicitHeight ?? 0;
            }

            PageSlot {
                id: homeLoader
                panel: win
                name: "home"
                sourceComponent: homePage
            }
            PageSlot {
                id: btLoader
                panel: win
                name: "bluetooth"
                sourceComponent: bluetoothPage
            }
            PageSlot {
                id: wifiLoader
                panel: win
                name: "wifi"
                sourceComponent: wifiPage
            }
            PageSlot {
                id: passLoader
                panel: win
                name: "wifiPassword"
                sourceComponent: passwordPage
            }
            PageSlot {
                id: soundLoader
                panel: win
                name: "sound"
                sourceComponent: soundPage
            }
        }
    }

    // ---------------------------------------------------------------- pages

    Component {
        id: homePage

        ColumnLayout {
            spacing: 12

            // Header
            RowLayout {
                Layout.fillWidth: true
                Text {
                    Layout.fillWidth: true
                    text: "Quick settings"
                    color: Theme.text
                    font.family: Theme.fontText
                    font.pixelSize: Theme.fontSize + 3
                    font.weight: Font.DemiBold
                }
                Text {
                    visible: UPower.displayDevice?.isLaptopBattery ?? false
                    text: Math.round((UPower.displayDevice?.percentage ?? 0) * 100) + "% battery"
                    color: Theme.textMuted
                    font.family: Theme.fontText
                    font.pixelSize: Theme.fontSize - 2
                }
            }

            // Tiles
            GridLayout {
                Layout.fillWidth: true
                columns: 2
                columnSpacing: 8
                rowSpacing: 8

                QuickTile {
                    icon: NetworkService.wifiEnabled ? (NetworkService.activeNetwork ? "wifi" : "wifi_find") : "wifi_off"
                    title: "Wi-Fi"
                    subtitle: NetworkService.wifiEnabled ? (NetworkService.activeNetwork?.ssid ?? "Not connected") : "Off"
                    active: NetworkService.wifiEnabled
                    hasPage: true
                    onToggled: NetworkService.toggleWifi()
                    onPageRequested: win.go("wifi")
                }
                QuickTile {
                    icon: BluetoothService.isPowered ? (BluetoothService.connectedDevicesCount > 0 ? "bluetooth_connected" : "bluetooth") : "bluetooth_disabled"
                    title: "Bluetooth"
                    subtitle: !BluetoothService.isPowered ? "Off" : BluetoothService.connectedDevicesCount > 0 ? BluetoothService.deviceName(BluetoothService.connectedDevices[0]) : "On"
                    active: BluetoothService.isPowered
                    hasPage: true
                    onToggled: BluetoothService.togglePower()
                    onPageRequested: win.go("bluetooth")
                }
                QuickTile {
                    icon: NotificationService.dndEnabled ? "do_not_disturb_on" : "do_not_disturb_off"
                    title: "Do not disturb"
                    subtitle: NotificationService.dndEnabled ? "On" : "Off"
                    active: NotificationService.dndEnabled
                    onToggled: NotificationService.toggleDnd()
                }
                QuickTile {
                    icon: AudioService.sourceMuted ? "mic_off" : "mic"
                    title: "Microphone"
                    subtitle: AudioService.sourceMuted ? "Muted" : (AudioService.micInUse ? "In use" : "On")
                    active: !AudioService.sourceMuted
                    hasPage: true
                    onToggled: AudioService.toggleSourceMute()
                    onPageRequested: win.go("sound")
                }
            }

            // Volume
            RowLayout {
                Layout.fillWidth: true
                spacing: 6
                QsSlider {
                    Layout.fillWidth: true
                    icon: AudioService.systemIcon
                    value: AudioService.volume
                    to: Math.max(1, AudioService.volume)
                    onMoved: v => AudioService.setVolume(v)
                    onIconClicked: AudioService.toggleMute()
                }
                IconButton {
                    icon: "tune"
                    size: 36
                    onClicked: win.go("sound")
                }
            }

            // Brightness (only monitors with a control, e.g. DDC)
            QsSlider {
                Layout.fillWidth: true
                visible: BrightnessService.available && BrightnessService.current !== null
                icon: BrightnessService.iconFor(BrightnessService.current?.brightness ?? 0)
                value: BrightnessService.current?.brightness ?? 0
                onMoved: v => BrightnessService.current?.set(v)
            }

            Flow {
                Layout.fillWidth: true
                spacing: 12
                KeyHint {
                    keys: "↑↓ jk"
                    label: "Move"
                }
                KeyHint {
                    keys: "Space ⏎"
                    label: "Toggle / open"
                }
                KeyHint {
                    keys: "W B S"
                    label: "Wi-Fi · BT · Sound"
                }
                KeyHint {
                    keys: "D M"
                    label: "DND · Mic"
                }
            }
        }
    }

    Component {
        id: bluetoothPage
        BluetoothPage {
            availableHeight: win.maxContentHeight
            onBackRequested: win.go("home")
        }
    }

    Component {
        id: wifiPage
        WifiPage {
            availableHeight: win.maxContentHeight
            onBackRequested: win.go("home")
            onPasswordRequested: ssid => {
                win.passwordSsid = ssid;
                win.go("wifiPassword");
            }
        }
    }

    Component {
        id: passwordPage
        WifiPasswordPage {
            targetSsid: win.passwordSsid
            onCancelled: win.go("wifi")
            onConnectClicked: password => {
                NetworkService.connect(win.passwordSsid, password);
                win.go("wifi");
            }
        }
    }

    Component {
        id: soundPage
        SoundPage {
            onBackRequested: win.go("home")
        }
    }
}
