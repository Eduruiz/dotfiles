// Keybinds (Super+/): the Hyprland binds that have a description, in their
// groups ("Shell: Launcher" → Shell). Read from Hyprland on every open.
// Keys: type to filter, Ctrl+J/K or ↑/↓ move in a column, Ctrl+H/L to the
// next column, Enter runs the selected one, Esc closes. A click on a row
// runs it.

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
            readonly property bool shown: ShellState.keybindsOpen && ShellState.keybindsScreen === modelData.name
            property string searchText: ""
            readonly property var results: KeybindService.search(searchText)
            // Groups that still have a bind after filtering, in their order
            readonly property var sections: KeybindService.groups.map(g => ({
                        group: g,
                        binds: results.filter(b => b.group === g)
                    })).filter(s => s.binds.length > 0)

            // Groups spread over the columns, biggest first, each to the one
            // with the fewest rows so far: every bind fits without scrolling.
            // [{ sections: [{ group, binds, start }], binds }] (start: the
            // section's first row in its column's binds)
            readonly property int columnCount: 4
            readonly property var columns: {
                const cols = Array.from({
                    length: columnCount
                }, () => ({
                            sections: [],
                            binds: [],
                            rows: 0
                        }));
                const bySize = sections.slice().sort((a, b) => b.binds.length - a.binds.length);
                for (const s of bySize) {
                    const c = cols.reduce((best, col) => col.rows < best.rows ? col : best, cols[0]);
                    c.sections.push({
                        group: s.group,
                        binds: s.binds,
                        start: c.binds.length
                    });
                    c.binds = c.binds.concat(s.binds);
                    c.rows += s.binds.length + 2;
                }
                return cols;
            }

            // Keyboard selection: column and row within that column's binds
            property int selCol: 0
            property int selRow: 0
            readonly property var selected: columns[selCol]?.binds[selRow]
            onColumnsChanged: {
                selCol = Math.max(0, columns.findIndex(c => c.binds.length > 0));
                selRow = 0;
            }

            function moveRow(step: int): void {
                const n = columns[selCol]?.binds.length ?? 0;
                if (n)
                    selRow = Math.max(0, Math.min(n - 1, selRow + step));
            }

            // To the next column that has binds, at the same row or its last
            function moveCol(step: int): void {
                for (let c = selCol + step; c >= 0 && c < columnCount; c += step) {
                    const n = columns[c].binds.length;
                    if (n) {
                        selCol = c;
                        selRow = Math.min(selRow, n - 1);
                        return;
                    }
                }
            }

            // Scrolls the flickable so a row is in view (a group's first row
            // with the group's title)
            function reveal(item: Item, first: bool): void {
                if (flick.height <= 0)
                    return;
                const y = item.mapToItem(columnsRow, 0, 0).y - (first ? 30 : 0);
                if (y < flick.contentY)
                    flick.contentY = y;
                else if (y + item.height > flick.contentY + flick.height)
                    flick.contentY = y + item.height - flick.height;
            }

            anchors {
                top: true
                bottom: true
                left: true
                right: true
            }
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.namespace: "casquinha-keybinds"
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
                ShellState.keybindsOpen = false;
            }

            function run(bind) {
                if (!bind?.runnable)
                    return;
                close();
                KeybindService.run(bind);
            }

            onShownChanged: {
                grab = false;
                if (shown) {
                    grabDelay.restart();
                    KeybindService.refresh();
                    search.text = "";
                    searchText = "";
                    flick.contentY = 0;
                    search.forceActiveFocus();
                }
            }

            Rectangle {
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
                width: Math.min(1600, win.width - 80)
                // The full list's height, kept while filtering: the panel
                // doesn't move or shrink under what is being read
                property real fullHeight: 0
                readonly property real contentHeight: content.implicitHeight + 24
                onContentHeightChanged: if (win.searchText === "" && KeybindService.binds.length > 0)
                    fullHeight = contentHeight
                height: Math.min(Math.max(contentHeight, fullHeight), win.height * 0.9)
                anchors.horizontalCenter: parent.horizontalCenter
                y: Math.max(24, (win.height - height) / 2) + (win.shown ? 0 : -16)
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
                    anchors.fill: parent
                    anchors.margins: 12
                    spacing: 12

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
                                text: "keyboard"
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
                                    text: "Search keybinds…"
                                    color: Theme.textMuted
                                    font: search.font
                                }

                                Keys.onPressed: event => {
                                    // Ctrl+H/J/K/L: the arrows (plain hjkl are typing;
                                    // plain ←/→ move the text cursor)
                                    const vim = event.modifiers & Qt.ControlModifier ? ({
                                            [Qt.Key_H]: Qt.Key_Left,
                                            [Qt.Key_J]: Qt.Key_Down,
                                            [Qt.Key_K]: Qt.Key_Up,
                                            [Qt.Key_L]: Qt.Key_Right
                                        })[event.key] : undefined;
                                    switch (vim ?? event.key) {
                                    case Qt.Key_Escape:
                                        win.close();
                                        break;
                                    case Qt.Key_Return:
                                    case Qt.Key_Enter:
                                        win.run(win.selected);
                                        break;
                                    case Qt.Key_Down:
                                        win.moveRow(1);
                                        break;
                                    case Qt.Key_Up:
                                        win.moveRow(-1);
                                        break;
                                    case Qt.Key_Left:
                                        if (!vim)
                                            return;
                                        win.moveCol(-1);
                                        break;
                                    case Qt.Key_Right:
                                        if (!vim)
                                            return;
                                        win.moveCol(1);
                                        break;
                                    case Qt.Key_Tab:
                                        win.moveCol(1);
                                        break;
                                    case Qt.Key_Backtab:
                                        win.moveCol(-1);
                                        break;
                                    default:
                                        return;
                                    }
                                    event.accepted = true;
                                }
                            }

                            Text {
                                text: win.results.length + (win.results.length === 1 ? " keybind" : " keybinds")
                                color: Theme.textMuted
                                font.family: Theme.fontText
                                font.pixelSize: Theme.fontSize - 2
                            }
                        }
                    }

                    // ---- Groups, in columns ----
                    Flickable {
                        id: flick
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        Layout.preferredHeight: columnsRow.implicitHeight
                        Layout.leftMargin: 8
                        Layout.rightMargin: 8
                        contentHeight: columnsRow.implicitHeight
                        clip: true
                        boundsBehavior: Flickable.StopAtBounds
                        ScrollBar.vertical: QsScrollBar {}

                        Row {
                            id: columnsRow
                            width: flick.width
                            spacing: 24
                            readonly property real columnWidth: (width - spacing * (win.columnCount - 1)) / win.columnCount

                            Repeater {
                                model: win.columns

                                Column {
                                    id: col
                                    required property var modelData
                                    required property int index
                                    width: columnsRow.columnWidth
                                    spacing: 16

                                    Repeater {
                                        model: col.modelData.sections

                                        Column {
                                            id: section
                                            required property var modelData
                                            width: col.width
                                            spacing: 2

                                            Text {
                                                leftPadding: 10
                                                bottomPadding: 4
                                                text: section.modelData.group.toUpperCase()
                                                color: Theme.primary
                                                font.family: Theme.fontText
                                                font.pixelSize: Theme.fontSize - 3
                                                font.weight: Font.Bold
                                                font.letterSpacing: 1
                                            }

                                            Repeater {
                                                model: section.modelData.binds

                                                Rectangle {
                                                    id: row
                                                    required property var modelData
                                                    required property int index
                                                    readonly property bool current: win.selCol === col.index && win.selRow === section.modelData.start + index
                                                    onCurrentChanged: if (current)
                                                        win.reveal(row, index === 0)
                                                    width: section.width
                                                    height: 30
                                                    radius: 12
                                                    color: current ? Theme.primaryContainer : rowMouse.containsMouse && row.modelData.runnable ? Theme.surface : "transparent"

                                                    RowLayout {
                                                        anchors.fill: parent
                                                        anchors.leftMargin: 10
                                                        anchors.rightMargin: 6
                                                        spacing: 10

                                                        Text {
                                                            Layout.fillWidth: true
                                                            text: row.modelData.label
                                                            elide: Text.ElideRight
                                                            color: row.current ? Theme.textOnPrimaryContainer : Theme.text
                                                            font.family: Theme.fontText
                                                            font.pixelSize: Theme.fontSize - 1
                                                        }

                                                        Row {
                                                            spacing: 4
                                                            Repeater {
                                                                model: row.modelData.keys
                                                                Rectangle {
                                                                    id: cap
                                                                    required property string modelData
                                                                    height: 22
                                                                    width: Math.max(height, capText.implicitWidth + 12)
                                                                    radius: 7
                                                                    color: Theme.surfaceHigh
                                                                    Text {
                                                                        id: capText
                                                                        anchors.centerIn: parent
                                                                        text: cap.modelData
                                                                        color: Theme.textMuted
                                                                        font.family: Theme.fontText
                                                                        font.pixelSize: Theme.fontSize - 3
                                                                        font.weight: Font.Medium
                                                                    }
                                                                }
                                                            }
                                                        }
                                                    }

                                                    MouseArea {
                                                        id: rowMouse
                                                        anchors.fill: parent
                                                        hoverEnabled: true
                                                        cursorShape: row.modelData.runnable ? Qt.PointingHandCursor : Qt.ArrowCursor
                                                        onClicked: win.run(row.modelData)
                                                    }
                                                }
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }

                    // ---- Empty state / hints ----
                    Text {
                        Layout.fillWidth: true
                        visible: win.results.length === 0
                        horizontalAlignment: Text.AlignHCenter
                        text: KeybindService.binds.length === 0 ? "No keybinds with a description" : "Nothing matches"
                        color: Theme.textMuted
                        font.family: Theme.fontText
                        font.pixelSize: Theme.fontSize - 2
                    }
                    Text {
                        Layout.alignment: Qt.AlignHCenter
                        Layout.bottomMargin: 2
                        text: "ctrl+hjkl move   ·   ↵ run   ·   esc close   ·   also ? in the launcher"
                        color: Theme.textMuted
                        font.family: Theme.fontText
                        font.pixelSize: Theme.fontSize - 4
                    }
                }
            }
        }
    }
}
