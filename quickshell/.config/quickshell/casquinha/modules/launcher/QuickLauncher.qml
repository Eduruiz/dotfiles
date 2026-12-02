// Quick launcher (Super): search box + vertical result list.
// Empty query shows the most used apps (frecency). Tab opens the app drawer
// carrying the typed text. Keys: ↑/↓ move, Enter opens, Tab drawer, Esc closes.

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
            readonly property bool shown: ShellState.launcherMode === "quick" && ShellState.launcherScreen === modelData.name
            property string searchText: ""
            readonly property int maxResults: 8
            readonly property var results: AppsService.quickQuery(searchText, maxResults)
            readonly property bool showingFrequent: searchText.trim() === ""

            anchors {
                top: true
                bottom: true
                left: true
                right: true
            }
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.namespace: "casquinha-launcher"
            WlrLayershell.keyboardFocus: shown ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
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

            onShownChanged: {
                if (shown) {
                    search.text = "";
                    searchText = "";
                    list.currentIndex = 0;
                    search.forceActiveFocus();
                }
            }
            onResultsChanged: list.currentIndex = 0

            Rectangle {
                id: dim
                anchors.fill: parent
                color: "black"
                opacity: win.shown ? 0.3 : 0
                Behavior on opacity {
                    NumberAnimation {
                        duration: 160
                    }
                }
                MouseArea {
                    anchors.fill: parent
                    onClicked: win.close()
                }
            }

            Rectangle {
                id: card
                width: Math.min(640, win.width - 80)
                height: content.implicitHeight + 24
                anchors.horizontalCenter: parent.horizontalCenter
                y: win.height * 0.18 + (win.shown ? 0 : -16)
                radius: 26
                color: Theme.background
                border.color: Theme.outline
                border.width: 1
                clip: true

                opacity: win.shown ? 1 : 0
                scale: win.shown ? 1 : 0.97
                Behavior on opacity {
                    NumberAnimation {
                        duration: 160
                    }
                }
                Behavior on scale {
                    NumberAnimation {
                        duration: 220
                        easing.type: Easing.OutBack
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
                        duration: 160
                        easing.type: Easing.OutCubic
                    }
                }

                MouseArea {
                    anchors.fill: parent
                }

                ColumnLayout {
                    id: content
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.top: parent.top
                    anchors.margins: 12
                    spacing: 8

                    // ---- Search field ----
                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 52
                        radius: height / 2
                        color: Theme.surface

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 18
                            anchors.rightMargin: 8
                            spacing: 12

                            Icon {
                                text: "search"
                                size: 22
                                color: Theme.primary
                            }

                            TextInput {
                                id: search
                                Layout.fillWidth: true
                                color: Theme.text
                                font.family: Theme.fontText
                                font.pixelSize: Theme.fontSize + 3
                                selectionColor: Theme.primaryContainer
                                selectedTextColor: Theme.onPrimaryContainer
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
                                    switch (event.key) {
                                    case Qt.Key_Escape:
                                        win.close();
                                        break;
                                    case Qt.Key_Return:
                                    case Qt.Key_Enter:
                                        win.launch(win.results[list.currentIndex]);
                                        break;
                                    case Qt.Key_Down:
                                        list.incrementCurrentIndex();
                                        break;
                                    case Qt.Key_Up:
                                        list.decrementCurrentIndex();
                                        break;
                                    case Qt.Key_Tab:
                                        ShellState.openDrawer(search.text);
                                        break;
                                    default:
                                        return;
                                    }
                                    event.accepted = true;
                                }
                            }

                            // "All apps" → drawer
                            Rectangle {
                                Layout.preferredHeight: 36
                                Layout.preferredWidth: allRow.implicitWidth + 24
                                radius: height / 2
                                color: allMouse.containsMouse ? Theme.surfaceHigh : "transparent"
                                border.color: Theme.outline
                                border.width: 1

                                Row {
                                    id: allRow
                                    anchors.centerIn: parent
                                    spacing: 6
                                    Icon {
                                        anchors.verticalCenter: parent.verticalCenter
                                        text: "apps"
                                        size: 18
                                        color: Theme.textMuted
                                    }
                                    Text {
                                        anchors.verticalCenter: parent.verticalCenter
                                        text: "All apps"
                                        color: Theme.text
                                        font.family: Theme.fontText
                                        font.pixelSize: Theme.fontSize - 2
                                    }
                                    Text {
                                        anchors.verticalCenter: parent.verticalCenter
                                        text: "⇥"
                                        color: Theme.textMuted
                                        font.family: Theme.fontText
                                        font.pixelSize: Theme.fontSize - 2
                                    }
                                }
                                MouseArea {
                                    id: allMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: ShellState.openDrawer(search.text)
                                }
                            }
                        }
                    }

                    // ---- Section label ----
                    Text {
                        Layout.leftMargin: 14
                        Layout.topMargin: 4
                        visible: win.results.length > 0
                        text: win.showingFrequent ? "FREQUENT" : "RESULTS"
                        color: Theme.textMuted
                        font.family: Theme.fontText
                        font.pixelSize: Theme.fontSize - 5
                        font.weight: Font.DemiBold
                        font.letterSpacing: 1.2
                    }

                    // ---- Results ----
                    ListView {
                        id: list
                        Layout.fillWidth: true
                        Layout.preferredHeight: contentHeight
                        interactive: false
                        model: win.results
                        spacing: 2
                        highlightMoveDuration: 100
                        highlightResizeDuration: 0
                        highlight: Rectangle {
                            radius: 16
                            color: Theme.primaryContainer
                        }

                        delegate: Item {
                            id: row
                            required property var modelData
                            required property int index
                            readonly property bool current: ListView.isCurrentItem
                            readonly property string subtitle: modelData.genericName || modelData.comment || ""
                            readonly property string src: AppsService.iconFor(modelData)
                            width: list.width
                            height: 56

                            Rectangle {
                                anchors.fill: parent
                                radius: 16
                                color: rowMouse.containsMouse && !row.current ? Theme.surface : "transparent"
                            }

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: 14
                                anchors.rightMargin: 16
                                spacing: 14

                                Item {
                                    Layout.preferredWidth: 34
                                    Layout.preferredHeight: 34
                                    IconImage {
                                        anchors.fill: parent
                                        visible: row.src !== ""
                                        source: row.src
                                        implicitSize: 34
                                    }
                                    Rectangle {
                                        anchors.fill: parent
                                        visible: row.src === ""
                                        radius: 10
                                        color: Theme.surfaceHigh
                                        Icon {
                                            anchors.centerIn: parent
                                            text: "apps"
                                            size: 20
                                            color: Theme.primary
                                        }
                                    }
                                }

                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: 0
                                    Text {
                                        Layout.fillWidth: true
                                        text: row.modelData.name
                                        elide: Text.ElideRight
                                        color: row.current ? Theme.onPrimaryContainer : Theme.text
                                        font.family: Theme.fontText
                                        font.pixelSize: Theme.fontSize + 1
                                        font.weight: Font.Medium
                                    }
                                    Text {
                                        Layout.fillWidth: true
                                        visible: row.subtitle !== ""
                                        text: row.subtitle
                                        elide: Text.ElideRight
                                        color: row.current ? Qt.alpha(Theme.onPrimaryContainer, 0.75) : Theme.textMuted
                                        font.family: Theme.fontText
                                        font.pixelSize: Theme.fontSize - 3
                                    }
                                }

                                Text {
                                    visible: row.current
                                    text: "↵"
                                    color: Theme.onPrimaryContainer
                                    font.family: Theme.fontText
                                    font.pixelSize: Theme.fontSize + 2
                                }
                            }

                            MouseArea {
                                id: rowMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                // Follow the mouse only when it actually moves: the list grows
                                // under a resting pointer and must not steal the selection.
                                property point last: Qt.point(-1, -1)
                                onPositionChanged: mouse => {
                                    const p = mapToItem(null, mouse.x, mouse.y);
                                    if (last.x >= 0 && (p.x !== last.x || p.y !== last.y))
                                        list.currentIndex = row.index;
                                    last = p;
                                }
                                onClicked: win.launch(row.modelData)
                            }
                        }
                    }

                    // ---- Empty states ----
                    Text {
                        Layout.fillWidth: true
                        Layout.topMargin: 6
                        Layout.bottomMargin: 10
                        visible: win.results.length === 0
                        horizontalAlignment: Text.AlignHCenter
                        text: win.showingFrequent ? "Start typing to search — your most used apps will show up here" : "No apps found · press ⇥ to browse all apps"
                        color: Theme.textMuted
                        font.family: Theme.fontText
                        font.pixelSize: Theme.fontSize - 2
                    }
                }
            }
        }
    }
}
