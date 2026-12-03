// Clipboard history (Super+V): search + list of cliphist entries.
// Images show a thumbnail, colors a swatch, links/paths an icon.
// Keys: type to filter, ↑/↓ move, Enter copies, Delete removes, Esc closes.

import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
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
            readonly property bool shown: ShellState.clipboardOpen && ShellState.clipboardScreen === modelData.name
            property string searchText: ""
            readonly property var results: {
                const q = searchText.trim().toLowerCase();
                const all = ClipboardService.entries;
                if (q === "")
                    return all;
                return all.filter(e => e.kind !== "image" && e.text.toLowerCase().includes(q));
            }

            anchors {
                top: true
                bottom: true
                left: true
                right: true
            }
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.namespace: "casquinha-clipboard"
            // Asked for a moment after opening: coming from another overlay,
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
            // Always mapped; transparent and click-through while closed.
            visible: true
            mask: shown ? null : passThrough
            Region {
                id: passThrough
            }

            function close() {
                ShellState.clipboardOpen = false;
            }

            function copy(entry) {
                if (!entry)
                    return;
                ClipboardService.copy(entry);
                close();
            }

            // The pointer counts (hover highlights, hover picks a row) only
            // once it really moves: opening under a resting pointer or the
            // results changing under it don't pick what happens to be there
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
                    pointerLive = false;
                    pointerAt = Qt.point(-1, -1);
                    ClipboardService.refresh();
                    search.text = "";
                    searchText = "";
                    list.currentIndex = 0;
                    list.positionViewAtBeginning();
                    search.forceActiveFocus();
                }
            }
            onResultsChanged: {
                list.currentIndex = 0;
                pointerLive = false;
            }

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

                // Window coordinates: the card's own open animation isn't a move
                HoverHandler {
                    readonly property point at: point.scenePosition
                    onAtChanged: if (hovered)
                        win.notePointer(at)
                }
                width: Math.min(680, win.width - 80)
                height: content.implicitHeight + 24
                anchors.horizontalCenter: parent.horizontalCenter
                y: win.height * 0.14 + (win.shown ? 0 : -16)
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
                            anchors.rightMargin: 18
                            spacing: 12

                            Icon {
                                text: "content_paste"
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
                                selectedTextColor: Theme.textOnPrimaryContainer
                                clip: true
                                onTextChanged: win.searchText = text

                                Text {
                                    anchors.verticalCenter: parent.verticalCenter
                                    visible: search.text === ""
                                    text: "Search clipboard…"
                                    color: Theme.textMuted
                                    font: search.font
                                }

                                Keys.onPressed: event => {
                                    // Ctrl+J/K: the arrows (plain j/k are typing)
                                    const vim = event.modifiers & Qt.ControlModifier ? ({
                                            [Qt.Key_J]: Qt.Key_Down,
                                            [Qt.Key_K]: Qt.Key_Up
                                        })[event.key] : undefined;
                                    switch (vim ?? event.key) {
                                    case Qt.Key_Escape:
                                        win.close();
                                        break;
                                    case Qt.Key_Return:
                                    case Qt.Key_Enter:
                                        win.copy(win.results[list.currentIndex]);
                                        break;
                                    case Qt.Key_Down:
                                        list.incrementCurrentIndex();
                                        break;
                                    case Qt.Key_Up:
                                        list.decrementCurrentIndex();
                                        break;
                                    case Qt.Key_Delete:
                                        ClipboardService.remove(win.results[list.currentIndex]);
                                        break;
                                    default:
                                        return;
                                    }
                                    event.accepted = true;
                                }
                            }

                            Text {
                                text: win.results.length + (win.results.length === 1 ? " item" : " items")
                                color: Theme.textMuted
                                font.family: Theme.fontText
                                font.pixelSize: Theme.fontSize - 2
                            }
                        }
                    }

                    // ---- Entries ----
                    ListView {
                        id: list
                        Layout.fillWidth: true
                        Layout.preferredHeight: Math.min(contentHeight, 520)
                        clip: true
                        model: win.results
                        spacing: 2
                        boundsBehavior: Flickable.StopAtBounds
                        highlightMoveDuration: 100
                        highlightResizeDuration: 0
                        highlight: Rectangle {
                            radius: 16
                            color: Theme.primaryContainer
                        }
                        ScrollBar.vertical: QsScrollBar {}

                        delegate: Item {
                            id: row
                            required property var modelData
                            required property int index
                            readonly property bool current: ListView.isCurrentItem
                            readonly property bool isImage: modelData.kind === "image"
                            readonly property string thumb: ClipboardService.thumbnails[modelData.id] ?? ""
                            width: list.width
                            height: isImage ? 84 : 52

                            Rectangle {
                                anchors.fill: parent
                                radius: 16
                                color: rowMouse.containsMouse && win.pointerLive && !row.current ? Theme.surface : "transparent"
                            }

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: 14
                                anchors.rightMargin: 12
                                spacing: 14

                                // Leading visual by kind
                                Item {
                                    Layout.preferredWidth: row.isImage ? 96 : 30
                                    Layout.preferredHeight: row.isImage ? 68 : 30

                                    Rectangle {
                                        anchors.fill: parent
                                        visible: row.isImage
                                        radius: 10
                                        color: Theme.surfaceHigh
                                        clip: true
                                        Image {
                                            anchors.fill: parent
                                            source: row.thumb
                                            fillMode: Image.PreserveAspectCrop
                                            asynchronous: true
                                            sourceSize.width: 192
                                            sourceSize.height: 136
                                        }
                                    }
                                    Rectangle {
                                        anchors.fill: parent
                                        visible: row.modelData.kind === "color"
                                        radius: 8
                                        color: row.modelData.color ?? "transparent"
                                        border.color: Theme.outline
                                        border.width: 1
                                    }
                                    Icon {
                                        anchors.centerIn: parent
                                        visible: !row.isImage && row.modelData.kind !== "color"
                                        text: row.modelData.kind === "link" ? "link" : row.modelData.kind === "path" ? "folder" : "notes"
                                        size: 20
                                        color: row.current ? Theme.textOnPrimaryContainer : Theme.textMuted
                                        Behavior on color {
                                            ColorAnimation {
                                                duration: 100
                                            }
                                        }
                                    }
                                }

                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: 2
                                    Text {
                                        Layout.fillWidth: true
                                        text: row.isImage ? "Image" : row.modelData.text
                                        elide: Text.ElideRight
                                        maximumLineCount: 2
                                        wrapMode: Text.WrapAnywhere
                                        textFormat: Text.PlainText
                                        color: row.current ? Theme.textOnPrimaryContainer : Theme.text
                                        Behavior on color {
                                            ColorAnimation {
                                                duration: 100
                                            }
                                        }
                                        font.family: row.modelData.kind === "text" ? Theme.fontText : Theme.fontMono
                                        font.pixelSize: Theme.fontSize - 1
                                    }
                                    Text {
                                        visible: row.isImage
                                        text: [row.modelData.width && row.modelData.height ? `${row.modelData.width}×${row.modelData.height}` : "", row.modelData.format ?? "", row.modelData.size ?? ""].filter(x => x).join(" · ")
                                        color: row.current ? Qt.alpha(Theme.textOnPrimaryContainer, 0.75) : Theme.textMuted
                                        Behavior on color {
                                            ColorAnimation {
                                                duration: 100
                                            }
                                        }
                                        font.family: Theme.fontText
                                        font.pixelSize: Theme.fontSize - 3
                                    }
                                }

                                // Remove button (on hover / current row), fading with the
                                // highlight sliding in (100 ms)
                                IconButton {
                                    readonly property bool shown: row.current || (rowMouse.containsMouse && win.pointerLive)
                                    opacity: shown ? 1 : 0
                                    enabled: shown
                                    Behavior on opacity {
                                        NumberAnimation {
                                            duration: 100
                                        }
                                    }
                                    icon: "delete"
                                    size: 30
                                    iconColor: row.current ? Theme.textOnPrimaryContainer : Theme.textMuted
                                    hoverColor: Qt.alpha(Theme.error, 0.2)
                                    onClicked: ClipboardService.remove(row.modelData)
                                }
                            }

                            MouseArea {
                                id: rowMouse
                                anchors.fill: parent
                                anchors.rightMargin: 48
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                // Follows the pointer only once it moves (win.pointerLive)
                                onPositionChanged: if (win.pointerLive)
                                    list.currentIndex = row.index
                                onClicked: win.copy(row.modelData)
                            }
                        }
                    }

                    // ---- Empty state / hints ----
                    Text {
                        Layout.fillWidth: true
                        Layout.topMargin: 6
                        Layout.bottomMargin: 6
                        visible: win.results.length === 0
                        horizontalAlignment: Text.AlignHCenter
                        text: ClipboardService.missing ? "cliphist isn't installed" : win.searchText !== "" ? "Nothing matches" : "Clipboard history is empty"
                        color: Theme.textMuted
                        font.family: Theme.fontText
                        font.pixelSize: Theme.fontSize - 2
                    }
                    Text {
                        Layout.alignment: Qt.AlignHCenter
                        Layout.bottomMargin: 2
                        text: "↵ copy   ·   del remove   ·   esc close"
                        color: Theme.textMuted
                        font.family: Theme.fontText
                        font.pixelSize: Theme.fontSize - 4
                    }
                }
            }
        }
    }
}
