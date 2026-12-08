// Quick launcher (Super): search box + vertical result list.
// Empty query shows the most used apps (frecency). Tab opens the app drawer
// carrying the typed text. Keys: ↑/↓ move, Enter opens, Tab drawer, Esc closes.

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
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
            // Modes by prefix: "." emoji, ";" clipboard, "=" calculator, "!" run
            // a command, "?" keybinds (runs one), else apps.
            readonly property string mode: searchText.startsWith(".") ? "emoji" : searchText.startsWith(";") ? "clipboard" : searchText.startsWith("=") ? "calc" : searchText.startsWith("!") ? "run" : searchText.startsWith("?") ? "keybinds" : "apps"
            readonly property string term: mode === "apps" ? searchText : searchText.slice(1)
            // Every mode yields items { kind, title, subtitle, src, glyph, material, payload }.
            readonly property var results: {
                if (mode === "emoji")
                    return EmojiService.search(term, 40).map(e => ({
                                kind: "emoji",
                                title: e.name,
                                subtitle: e.group,
                                glyph: e.emoji,
                                payload: e
                            }));
                if (mode === "clipboard") {
                    const q = term.trim().toLowerCase();
                    return ClipboardService.entries.filter(e => q === "" || (e.kind !== "image" && e.text.toLowerCase().includes(q))).slice(0, 30).map(e => ({
                                kind: "clip",
                                title: e.kind === "image" ? "Image" : e.text,
                                subtitle: e.kind === "image" ? [e.format, e.size].filter(x => x).join(" · ") : e.kind,
                                material: e.kind === "image" ? "image" : e.kind === "link" ? "link" : e.kind === "color" ? "palette" : "notes",
                                thumb: e.kind === "image" ? (ClipboardService.thumbnails[e.id] ?? "") : "",
                                swatch: e.kind === "color" ? e.color : undefined,
                                payload: e
                            }));
                }
                if (mode === "keybinds")
                    return KeybindService.search(term).filter(b => b.runnable).slice(0, 30).map(b => ({
                                kind: "bind",
                                title: b.label,
                                subtitle: `${b.group} · ${b.keys.join(" + ")}`,
                                material: "keyboard",
                                payload: b
                            }));
                if (mode === "run")
                    return term.trim() !== "" ? [
                        {
                            kind: "run",
                            title: term.trim(),
                            subtitle: I18n.tr("Enter runs it in the background · Shift+Enter in a terminal"),
                            material: "terminal",
                            payload: term.trim()
                        }
                    ] : [];
                if (mode === "calc")
                    return calcResult !== "" ? [
                        {
                            kind: "calc",
                            title: calcResult,
                            subtitle: I18n.tr("Enter copies the result"),
                            material: "calculate",
                            payload: calcResult
                        }
                    ] : [];
                return AppsService.quickQuery(searchText, maxResults).map(a => ({
                            kind: "app",
                            title: a.name,
                            subtitle: a.genericName || a.comment || "",
                            src: AppsService.iconFor(a),
                            payload: a
                        }));
            }
            readonly property bool showingFrequent: searchText.trim() === ""

            // The clipboard history is read on demand: load it when entering ";".
            onModeChanged: {
                if (mode === "clipboard")
                    ClipboardService.refresh();
                else if (mode === "keybinds")
                    KeybindService.refresh();
            }

            // ---- calculator (qalc, from libqalculate) ----
            property string calcResult: ""
            onTermChanged: if (mode === "calc")
                calcDebounce.restart()
            Timer {
                id: calcDebounce
                interval: 150
                onTriggered: {
                    const expr = win.term.trim();
                    if (expr === "") {
                        win.calcResult = "";
                        return;
                    }
                    // Expression passed as an argument, never interpolated.
                    calcProc.command = ["qalc", "-t", "--", expr];
                    calcProc.running = true;
                }
            }
            Process {
                id: calcProc
                stdout: StdioCollector {
                    onStreamFinished: win.calcResult = text.trim().split("\n").pop() ?? ""
                }
            }

            anchors {
                top: true
                bottom: true
                left: true
                right: true
            }
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.namespace: "casquinha-launcher"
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

            function launch(item, inTerminal) {
                if (!item)
                    return;
                if (item.kind === "run")
                    runCommand(item.payload, inTerminal);
                else if (item.kind === "app")
                    AppsService.launch(item.payload);
                else if (item.kind === "emoji")
                    EmojiService.copy(item.payload);
                else if (item.kind === "clip")
                    ClipboardService.copy(item.payload);
                else if (item.kind === "calc")
                    Quickshell.execDetached(["wl-copy", "--", item.payload]);
                else if (item.kind === "bind")
                    KeybindService.run(item.payload);
                close();
            }

            // "!" commands run from the home folder through sh, the command as
            // an argument (never interpolated). In the background a failure
            // shows a notification; in a terminal, kitty stays open at the end.
            function runCommand(cmd: string, inTerminal: bool): void {
                if (inTerminal)
                    Quickshell.execDetached(["sh", "-c", 'cd "$HOME" && exec kitty --hold sh -c "$1"', "sh", cmd]);
                else
                    Quickshell.execDetached(["sh", "-c", 'cd "$HOME" && sh -c "$1" >/dev/null 2>&1 || notify-send -a Launcher "Command failed" "$1"', "sh", cmd]);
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
                    search.text = ShellState.launcherPrefill;
                    searchText = search.text;
                    search.cursorPosition = search.text.length;
                    list.currentIndex = 0;
                    search.forceActiveFocus();
                    pointerLive = false;
                    pointerAt = Qt.point(-1, -1);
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
                    id: pointer
                    readonly property point at: point.scenePosition
                    onAtChanged: if (hovered)
                        win.notePointer(at)
                }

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
                                selectedTextColor: Theme.textOnPrimaryContainer
                                clip: true
                                onTextChanged: win.searchText = text

                                Text {
                                    anchors.verticalCenter: parent.verticalCenter
                                    visible: search.text === ""
                                    text: I18n.tr("Search apps…   . emoji   ; clipboard   = calculate   ! run   ? keybinds")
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
                                        win.launch(win.results[list.currentIndex], (event.modifiers & Qt.ShiftModifier) !== 0);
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
                                color: allMouse.containsMouse && win.pointerLive ? Theme.surfaceHigh : "transparent"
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
                        text: win.mode === "emoji" ? "EMOJI" : win.mode === "clipboard" ? "CLIPBOARD" : win.mode === "calc" ? "CALCULATOR" : win.mode === "run" ? "RUN" : win.mode === "keybinds" ? "KEYBINDS" : win.showingFrequent ? "FREQUENT" : "RESULTS"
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
                            readonly property string subtitle: modelData.subtitle ?? ""
                            readonly property string src: modelData.src ?? ""
                            width: list.width
                            height: 56

                            Rectangle {
                                anchors.fill: parent
                                radius: 16
                                color: rowMouse.containsMouse && win.pointerLive && !row.current ? Theme.surface : "transparent"
                            }

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: 14
                                anchors.rightMargin: 16
                                spacing: 14

                                Item {

                                    readonly property bool hasThumb: (row.modelData.thumb ?? "") !== ""

                                    Layout.preferredWidth: hasThumb ? 60 : 34

                                    Layout.preferredHeight: hasThumb ? 42 : 34

                                    // Clipboard image thumbnail

                                    Rectangle {

                                        anchors.fill: parent

                                        visible: parent.hasThumb

                                        radius: 8

                                        color: Theme.surfaceHigh

                                        clip: true

                                        Image {

                                            anchors.fill: parent

                                            source: row.modelData.thumb ?? ""

                                            fillMode: Image.PreserveAspectCrop

                                            asynchronous: true

                                            sourceSize.width: 120

                                            sourceSize.height: 84
                                        }
                                    }

                                    // Clipboard color swatch

                                    Rectangle {

                                        anchors.fill: parent

                                        visible: row.modelData.swatch !== undefined

                                        radius: 10

                                        color: row.modelData.swatch ?? "transparent"

                                        border.color: Theme.outline

                                        border.width: 1
                                    }
                                    IconImage {
                                        anchors.fill: parent
                                        visible: row.src !== ""
                                        source: row.src
                                        implicitSize: 34
                                    }
                                    Text {
                                        anchors.centerIn: parent
                                        visible: row.modelData.kind === "emoji"
                                        text: row.modelData.glyph ?? ""
                                        font.pixelSize: 26
                                    }
                                    Rectangle {
                                        anchors.fill: parent
                                        visible: row.src === "" && row.modelData.kind !== "emoji" && !parent.hasThumb && row.modelData.swatch === undefined
                                        radius: 10
                                        color: Theme.surfaceHigh
                                        Icon {
                                            anchors.centerIn: parent
                                            text: row.modelData.material ?? "apps"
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
                                        text: row.modelData.title
                                        elide: Text.ElideRight
                                        maximumLineCount: 1
                                        textFormat: Text.PlainText
                                        color: row.current ? Theme.textOnPrimaryContainer : Theme.text
                                        Behavior on color {
                                            ColorAnimation {
                                                duration: 100
                                            }
                                        }
                                        font.family: Theme.fontText
                                        font.pixelSize: Theme.fontSize + 1
                                        font.weight: Font.Medium
                                    }
                                    Text {
                                        Layout.fillWidth: true
                                        visible: row.subtitle !== ""
                                        text: row.subtitle
                                        elide: Text.ElideRight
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

                                // Fades with the highlight sliding in (100 ms)
                                Text {
                                    opacity: row.current ? 1 : 0
                                    Behavior on opacity {
                                        NumberAnimation {
                                            duration: 100
                                        }
                                    }
                                    text: "↵"
                                    color: Theme.textOnPrimaryContainer
                                    font.family: Theme.fontText
                                    font.pixelSize: Theme.fontSize + 2
                                }
                            }

                            MouseArea {
                                id: rowMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                // Follows the pointer only once it moves (win.pointerLive)
                                onPositionChanged: if (win.pointerLive)
                                    list.currentIndex = row.index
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
                        text: win.mode === "calc" ? I18n.tr("Type an expression: =2*3+10%, =20 USD to BRL") : win.mode === "run" ? I18n.tr("Type a command: !~/script.sh") : win.mode !== "apps" ? I18n.tr("Nothing found") : win.showingFrequent ? I18n.tr("Start typing to search — your most used apps will show up here") : I18n.tr("No apps found · press ⇥ to browse all apps")
                        color: Theme.textMuted
                        font.family: Theme.fontText
                        font.pixelSize: Theme.fontSize - 2
                    }
                }
            }
        }
    }
}
