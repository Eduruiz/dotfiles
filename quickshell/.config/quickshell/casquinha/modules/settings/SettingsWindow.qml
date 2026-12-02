// Settings window (Super+C): pages on the left, the current one on the
// right. A regular window (floated and centered by a Hyprland rule on its
// title) so it can stay open while changes are tried; everything applies
// at once (Settings writes settings.json).
//
// Keyboard: in the sidebar ↑/↓ (k/j) pick a page, →/l/Enter/Tab go into it.
// In the page arrows/hjkl/Tab walk its controls (each takes Enter/Space,
// sliders and choices also ←/→); ← at the left edge or Esc go back to the
// sidebar; Esc in the sidebar closes.

pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.services
import qs.components
import qs.modules.settings.pages

FloatingWindow {
    id: win

    readonly property var pages: [
        {
            id: "appearance",
            label: "Appearance",
            icon: "palette"
        },
        {
            id: "login",
            label: "Login screen",
            icon: "login"
        },
        {
            id: "notifications",
            label: "Notifications & OSD",
            icon: "notifications"
        },
        {
            id: "weather",
            label: "Weather",
            icon: "partly_cloudy_day"
        },
        {
            id: "capture",
            label: "Capture",
            icon: "screenshot_region"
        },
        {
            id: "system",
            label: "System",
            icon: "tune"
        }
    ]
    readonly property var pageComponents: ({
            appearance: appearancePage,
            login: loginPage,
            notifications: notificationsPage,
            weather: weatherPage,
            capture: capturePage,
            system: systemPage
        })

    // Hyprland's rule matches this title
    title: "casquinha Settings"
    implicitWidth: 1000
    implicitHeight: 720
    minimumSize: Qt.size(760, 520)
    color: Theme.background
    visible: true

    onVisibleChanged: if (!visible)
        ShellState.settingsOpen = false

    function isInside(item: Item, area: Item): bool {
        for (let p = item; p; p = p.parent)
            if (p === area)
                return true;
        return false;
    }

    // Next/previous focusable control inside `area`
    function moveFocus(area: Item, forward: bool): bool {
        let item = root.Window.activeFocusItem;
        if (!item || !isInside(item, area))
            item = area;
        for (let i = 0; i < 400 && item; i++) {
            item = item.nextItemInFocusChain(forward);
            if (item && item !== area && isInside(item, area) && item.visible && item.enabled) {
                item.forceActiveFocus(forward ? Qt.TabFocusReason : Qt.BacktabFocusReason);
                return true;
            }
        }
        return false;
    }

    function focusSidebar(): void {
        const i = Math.max(0, pages.findIndex(p => p.id === ShellState.settingsPage));
        navRepeater.itemAt(i)?.forceActiveFocus();
    }

    function focusContent(): void {
        pageHolder.forceActiveFocus();
        moveFocus(pageHolder, true);
    }

    // A page opened from outside (IPC, a click) moves the sidebar focus too
    Connections {
        target: ShellState
        function onSettingsPageChanged() {
            const item = root.Window.activeFocusItem;
            if (!item || !win.isInside(item, pageHolder))
                win.focusSidebar();
        }
    }

    // Keeps the focused control in view while walking a long page
    Connections {
        target: root.Window
        function onActiveFocusItemChanged() {
            const item = root.Window.activeFocusItem;
            if (!item || !win.isInside(item, pageHolder))
                return;
            const y = item.mapToItem(pageHolder, 0, 0).y;
            const margin = 24;
            if (y - margin < flick.contentY)
                flick.contentY = Math.max(0, y - margin);
            else if (y + item.height + margin > flick.contentY + flick.height)
                flick.contentY = Math.min(flick.contentHeight - flick.height, y + item.height + margin - flick.height);
        }
    }

    Item {
        id: root
        anchors.fill: parent
        focus: true

        Component.onCompleted: win.focusSidebar()

        Keys.onPressed: event => {
            const inSidebar = win.isInside(root.Window.activeFocusItem, sidebar);
            const k = event.key;
            if (k === Qt.Key_Escape) {
                if (inSidebar)
                    ShellState.settingsOpen = false;
                else
                    win.focusSidebar();
            } else if (inSidebar) {
                if (k === Qt.Key_Down || k === Qt.Key_J || k === Qt.Key_Up || k === Qt.Key_K) {
                    const d = (k === Qt.Key_Down || k === Qt.Key_J) ? 1 : -1;
                    const i = Math.max(0, Math.min(win.pages.length - 1, win.pages.findIndex(p => p.id === ShellState.settingsPage) + d));
                    ShellState.settingsPage = win.pages[i].id;
                    win.focusSidebar();
                } else if (k === Qt.Key_Right || k === Qt.Key_L || k === Qt.Key_Return || k === Qt.Key_Enter || k === Qt.Key_Tab) {
                    win.focusContent();
                } else {
                    return;
                }
            } else {
                if (k === Qt.Key_Down || k === Qt.Key_J || k === Qt.Key_Right || k === Qt.Key_L || k === Qt.Key_Tab)
                    win.moveFocus(pageHolder, true);
                else if (k === Qt.Key_Up || k === Qt.Key_K || k === Qt.Key_Backtab)
                    win.moveFocus(pageHolder, false);
                else if (k === Qt.Key_Left || k === Qt.Key_H)
                    win.focusSidebar();
                else
                    return;
            }
            event.accepted = true;
        }

        RowLayout {
            anchors.fill: parent
            spacing: 0

            // ------------------------------------------------ sidebar
            Rectangle {
                id: sidebar
                Layout.fillHeight: true
                Layout.preferredWidth: 230
                color: Theme.surface

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 14
                    spacing: 4

                    RowLayout {
                        Layout.bottomMargin: 14
                        Layout.leftMargin: 6
                        spacing: 10
                        Icon {
                            text: "settings"
                            size: 22
                            color: Theme.primary
                        }
                        Text {
                            text: "Settings"
                            color: Theme.text
                            font.family: Theme.fontText
                            font.pixelSize: Theme.fontSize + 3
                            font.weight: Font.DemiBold
                        }
                    }

                    Repeater {
                        id: navRepeater
                        model: win.pages

                        Rectangle {
                            id: nav
                            required property var modelData
                            readonly property bool current: ShellState.settingsPage === modelData.id

                            Layout.fillWidth: true
                            implicitHeight: 42
                            radius: 14
                            color: current ? Qt.alpha(Theme.primary, 0.22) : navHover.hovered ? Theme.surfaceHigh : "transparent"
                            activeFocusOnTab: true
                            FocusRing {}

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: 12
                                spacing: 12
                                Icon {
                                    text: nav.modelData.icon
                                    size: 20
                                    filled: nav.current
                                    color: nav.current ? Theme.primary : Theme.text
                                }
                                Text {
                                    Layout.fillWidth: true
                                    text: nav.modelData.label
                                    color: nav.current ? Theme.primary : Theme.text
                                    font.family: Theme.fontText
                                    font.pixelSize: Theme.fontSize - 1
                                    font.weight: nav.current ? Font.DemiBold : Font.Normal
                                }
                            }
                            HoverHandler {
                                id: navHover
                                cursorShape: Qt.PointingHandCursor
                            }
                            TapHandler {
                                onTapped: ShellState.settingsPage = nav.modelData.id
                            }
                        }
                    }

                    Item {
                        Layout.fillHeight: true
                    }

                    Flow {
                        Layout.fillWidth: true
                        spacing: 8
                        KeyHint {
                            keys: "↑↓ jk"
                            label: "Page"
                        }
                        KeyHint {
                            keys: "→ l ⏎"
                            label: "Enter"
                        }
                        KeyHint {
                            keys: "Esc"
                            label: "Back / close"
                        }
                    }
                }
            }

            // ------------------------------------------------ page
            Flickable {
                id: flick
                Layout.fillWidth: true
                Layout.fillHeight: true
                contentHeight: pageHolder.implicitHeight + 64
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                Behavior on contentY {
                    NumberAnimation {
                        duration: 140
                        easing.type: Easing.OutCubic
                    }
                }
                QsScrollBar.vertical: QsScrollBar {}

                Item {
                    id: pageHolder
                    x: 32
                    y: 32
                    width: Math.min(flick.width - 64, 820)
                    implicitHeight: pageLoader.item?.implicitHeight ?? 0

                    Loader {
                        id: pageLoader
                        width: parent.width
                        sourceComponent: win.pageComponents[ShellState.settingsPage] ?? win.pageComponents.appearance
                        onLoaded: flick.contentY = 0
                    }
                }
            }
        }
    }

    Component {
        id: appearancePage
        AppearancePage {}
    }
    Component {
        id: loginPage
        LoginPage {}
    }
    Component {
        id: notificationsPage
        NotificationsPage {}
    }
    Component {
        id: weatherPage
        WeatherPage {}
    }
    Component {
        id: capturePage
        CapturePage {}
    }
    Component {
        id: systemPage
        SystemPage {}
    }
}
