// App drawer: search + category sidebar + icon grid. Secondary to the quick
// launcher (opened from it with Tab), for browsing when you don't remember a name.
// Keys: type to search, arrows move in the grid, Enter opens,
// Tab/Shift+Tab switch category, Esc closes.

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Widgets
import qs.services
import qs.components

Scope {
    Variants {
        model: Quickshell.screens

        PanelWindow {
            id: win

            required property var modelData
            // One window per monitor; only the one the overlay opened on shows.
            screen: modelData
            readonly property bool shown: ShellState.launcherMode === "drawer" && ShellState.launcherScreen === modelData.name
            property string categoryId: "all"
            property string searchText: ""
            readonly property var results: AppsService.query(categoryId, searchText)

            // Open on the focused monitor.

            anchors {
                top: true
                bottom: true
                left: true
                right: true
            }
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.namespace: "casquinha-drawer"
            // Asked for a moment after opening: coming from the quick launcher,
            // Hyprland handles its release after this request and gives the
            // keyboard back to the window under it
            WlrLayershell.keyboardFocus: grab ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
            property bool grab: false
            Timer {
                id: grabDelay
                interval: 50
                onTriggered: win.grab = win.shown
            }
            color: "transparent"
            // Always mapped (creating the layer surface on every open is slow);
            // when closed it's fully transparent and lets input pass through.
            visible: true
            mask: shown ? null : passThrough
            Region {
                id: passThrough
            }

            function close() {
                ShellState.closeLauncher();
            }

            function launch(entry) {
                if (!entry)
                    return;
                AppsService.launch(entry);
                close();
            }

            function cycleCategory(step) {
                const cats = AppsService.categories;
                const i = cats.findIndex(c => c.id === categoryId);
                categoryId = cats[(i + step + cats.length) % cats.length].id;
            }

            // The pointer counts (hover highlights, hover picks a row) only
            // once it really moves: opening under a resting pointer (moved to
            // the middle by a workspace switch) or the results changing under
            // it don't pick what happens to be there
            property bool pointerLive: false
            property point pointerAt: Qt.point(-1, -1)
            function notePointer(p: point): void {
                if (pointerAt.x >= 0 && (p.x !== pointerAt.x || p.y !== pointerAt.y))
                    pointerLive = true;
                pointerAt = p;
            }

            onShownChanged: {
                grab = false;
                if (shown) {
                    grabDelay.restart();
                    search.text = ShellState.handoffText;
                    searchText = search.text;
                    categoryId = "all";
                    grid.currentIndex = 0;
                    search.forceActiveFocus();
                    pointerLive = false;
                    pointerAt = Qt.point(-1, -1);
                }
            }
            onResultsChanged: {
                grid.currentIndex = 0;
                pointerLive = false;
            }

            // Dimmed backdrop; clicking it closes.
            Rectangle {
                id: dim
                anchors.fill: parent
                color: "black"
                opacity: win.shown ? 0.45 : 0
                Behavior on opacity {
                    NumberAnimation {
                        duration: 200
                    }
                }
                MouseArea {
                    anchors.fill: parent
                    onClicked: win.close()
                }
            }

            Rectangle {
                id: card
                // Window coordinates: the card's own open animation isn't a move
                HoverHandler {
                    id: pointer
                    readonly property point at: point.scenePosition
                    onAtChanged: if (hovered)
                        win.notePointer(at)
                }

                width: Math.min(1000, win.width - 80)
                height: Math.min(660, win.height - 120)
                anchors.horizontalCenter: parent.horizontalCenter
                y: (win.height - height) / 2 + (win.shown ? 0 : 24)
                radius: 26
                color: Theme.background
                border.color: Theme.outline
                border.width: 1

                opacity: win.shown ? 1 : 0
                scale: win.shown ? 1 : 0.96
                Behavior on opacity {
                    NumberAnimation {
                        duration: 180
                    }
                }
                Behavior on scale {
                    NumberAnimation {
                        duration: 260
                        easing.type: Easing.OutBack
                    }
                }
                Behavior on y {
                    NumberAnimation {
                        duration: 260
                        easing.type: Easing.OutCubic
                    }
                }

                // Swallow clicks so they don't reach the backdrop.
                MouseArea {
                    anchors.fill: parent
                }

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 22
                    spacing: 16

                    // ---- Search field ----
                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 54
                        radius: height / 2
                        color: Theme.surface
                        border.color: search.activeFocus ? Theme.primary : "transparent"
                        border.width: 2
                        Behavior on border.color {
                            ColorAnimation {
                                duration: 150
                            }
                        }

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 20
                            anchors.rightMargin: 20
                            spacing: 12

                            Icon {
                                text: "search"
                                size: 24
                                color: Theme.primary
                            }

                            TextInput {
                                id: search
                                Layout.fillWidth: true
                                color: Theme.text
                                font.family: Theme.fontText
                                font.pixelSize: Theme.fontSize + 3
                                selectionColor: Theme.primaryContainer
                                selectedTextColor: Theme.textOnPrimaryContainer
                                clip: true
                                onTextChanged: win.searchText = text

                                Text {
                                    anchors.verticalCenter: parent.verticalCenter
                                    visible: search.text === ""
                                    text: "Search apps…"
                                    color: Theme.textMuted
                                    font: search.font
                                }

                                Keys.onPressed: event => {
                                    // Ctrl+H/J/K/L: the arrows (plain hjkl are typing)
                                    const vim = event.modifiers & Qt.ControlModifier ? ({
                                            [Qt.Key_J]: Qt.Key_Down,
                                            [Qt.Key_K]: Qt.Key_Up,
                                            [Qt.Key_H]: Qt.Key_Left,
                                            [Qt.Key_L]: Qt.Key_Right
                                        })[event.key] : undefined;
                                    switch (vim ?? event.key) {
                                    case Qt.Key_Escape:
                                        win.close();
                                        break;
                                    case Qt.Key_Return:
                                    case Qt.Key_Enter:
                                        win.launch(win.results[grid.currentIndex]);
                                        break;
                                    case Qt.Key_Tab:
                                        win.cycleCategory(1);
                                        break;
                                    case Qt.Key_Backtab:
                                        win.cycleCategory(-1);
                                        break;
                                    case Qt.Key_Down:
                                        grid.moveCurrentIndexDown();
                                        break;
                                    case Qt.Key_Up:
                                        grid.moveCurrentIndexUp();
                                        break;
                                    case Qt.Key_Right:
                                        grid.moveCurrentIndexRight();
                                        break;
                                    case Qt.Key_Left:
                                        grid.moveCurrentIndexLeft();
                                        break;
                                    default:
                                        return;
                                    }
                                    event.accepted = true;
                                }
                            }

                            Text {
                                text: win.results.length + (win.results.length === 1 ? " app" : " apps")
                                color: Theme.textMuted
                                font.family: Theme.fontText
                                font.pixelSize: Theme.fontSize - 2
                            }
                        }
                    }

                    // ---- Categories (sidebar) + app grid ----
                    RowLayout {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        spacing: 16

                        Column {
                            id: sidebar
                            Layout.preferredWidth: 196
                            Layout.alignment: Qt.AlignTop
                            spacing: 2

                            Repeater {
                                model: AppsService.categories

                                Rectangle {
                                    id: tab
                                    required property var modelData
                                    readonly property bool current: modelData.id === win.categoryId
                                    readonly property int n: AppsService.count(modelData.id)
                                    visible: n > 0
                                    width: sidebar.width
                                    height: 40
                                    radius: height / 2
                                    color: current ? Theme.primaryContainer : tabMouse.containsMouse && win.pointerLive ? Theme.surface : "transparent"
                                    Behavior on color {
                                        ColorAnimation {
                                            duration: 150
                                        }
                                    }

                                    RowLayout {
                                        anchors.fill: parent
                                        anchors.leftMargin: 14
                                        anchors.rightMargin: 14
                                        spacing: 10
                                        Icon {
                                            text: tab.modelData.icon
                                            size: 20
                                            filled: tab.current
                                            color: tab.current ? Theme.primary : Theme.textMuted
                                            Behavior on color {
                                                ColorAnimation {
                                                    duration: 150
                                                }
                                            }
                                        }
                                        Text {
                                            Layout.fillWidth: true
                                            text: tab.modelData.label
                                            color: tab.current ? Theme.textOnPrimaryContainer : Theme.text
                                            Behavior on color {
                                                ColorAnimation {
                                                    duration: 150
                                                }
                                            }
                                            font.family: Theme.fontText
                                            font.pixelSize: Theme.fontSize - 1
                                            font.weight: tab.current ? Font.DemiBold : Font.Normal
                                        }
                                        Text {
                                            text: tab.n
                                            color: tab.current ? Qt.alpha(Theme.textOnPrimaryContainer, 0.75) : Theme.textMuted
                                            Behavior on color {
                                                ColorAnimation {
                                                    duration: 150
                                                }
                                            }
                                            font.family: Theme.fontText
                                            font.pixelSize: Theme.fontSize - 3
                                            font.features: {
                                                "tnum": 1
                                            }
                                        }
                                    }

                                    MouseArea {
                                        id: tabMouse
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: {
                                            win.categoryId = tab.modelData.id;
                                            search.forceActiveFocus();
                                        }
                                    }
                                }
                            }
                        }

                        Rectangle {
                            Layout.fillHeight: true
                            Layout.preferredWidth: 1
                            color: Theme.outline
                        }

                        // ---- App grid ----
                        GridView {
                            id: grid
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            clip: true
                            cellWidth: Math.floor(width / Math.max(1, Math.floor(width / 128)))
                            cellHeight: 118
                            model: win.results
                            boundsBehavior: Flickable.StopAtBounds
                            highlightFollowsCurrentItem: true
                            highlightMoveDuration: 120

                            highlight: Rectangle {
                                radius: 18
                                color: Theme.primaryContainer
                            }

                            delegate: Item {
                                id: cell
                                required property var modelData
                                required property int index
                                width: grid.cellWidth
                                height: grid.cellHeight

                                Rectangle {
                                    anchors.fill: parent
                                    anchors.margins: 4
                                    radius: 18
                                    color: cellMouse.containsMouse && win.pointerLive && !cell.GridView.isCurrentItem ? Theme.surface : "transparent"
                                }

                                ColumnLayout {
                                    anchors.centerIn: parent
                                    width: parent.width - 16
                                    spacing: 8

                                    Item {
                                        Layout.alignment: Qt.AlignHCenter
                                        implicitWidth: 52
                                        implicitHeight: 52
                                        readonly property string src: AppsService.iconFor(cell.modelData)
                                        scale: cellMouse.containsMouse && win.pointerLive ? 1.08 : 1
                                        Behavior on scale {
                                            NumberAnimation {
                                                duration: 140
                                                easing.type: Easing.OutBack
                                            }
                                        }

                                        IconImage {
                                            anchors.fill: parent
                                            visible: parent.src !== ""
                                            source: parent.src
                                            implicitSize: 52
                                        }
                                        // No icon in the theme: Material fallback.
                                        Rectangle {
                                            anchors.fill: parent
                                            visible: parent.src === ""
                                            radius: 14
                                            color: Theme.surfaceHigh
                                            Icon {
                                                anchors.centerIn: parent
                                                text: "apps"
                                                size: 28
                                                color: Theme.primary
                                            }
                                        }
                                    }
                                    Text {
                                        Layout.fillWidth: true
                                        horizontalAlignment: Text.AlignHCenter
                                        text: cell.modelData.name
                                        elide: Text.ElideRight
                                        maximumLineCount: 2
                                        wrapMode: Text.Wrap
                                        color: cell.GridView.isCurrentItem ? Theme.textOnPrimaryContainer : Theme.text
                                        Behavior on color {
                                            ColorAnimation {
                                                duration: 100
                                            }
                                        }
                                        font.family: Theme.fontText
                                        font.pixelSize: Theme.fontSize - 2
                                    }
                                }

                                MouseArea {
                                    id: cellMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: win.launch(cell.modelData)
                                }
                            }

                            // Empty state
                            Column {
                                anchors.centerIn: parent
                                visible: win.results.length === 0
                                spacing: 8
                                Icon {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    text: "search_off"
                                    size: 48
                                    color: Theme.textMuted
                                }
                                Text {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    text: "No apps found"
                                    color: Theme.textMuted
                                    font.family: Theme.fontText
                                    font.pixelSize: Theme.fontSize
                                }
                            }
                        }
                    }

                    // ---- Key hints ----
                    Text {
                        Layout.alignment: Qt.AlignHCenter
                        text: "↵ open   ·   ⇥ category   ·   ↑↓←→ move   ·   esc close"
                        color: Theme.textMuted
                        font.family: Theme.fontText
                        font.pixelSize: Theme.fontSize - 4
                    }
                }
            }
        }
    }
}
