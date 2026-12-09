// Updates panel: one tile per source (pacman, Flatpak, shell) with the count,
// Update and Details; Details slides in the list with the warnings on top.
//
// Keyboard, home: ←/→/Tab move between tiles and "Update everything",
// Enter opens the details (or runs "Update everything"), U updates the
// selected source, Shift+U everything, 1–3 open a source's details,
// R checks again, Esc closes.
// Details: Esc/Backspace/← back, U update, ↑/↓/PgUp/PgDn/Home/End scroll,
// Tab selects an Arch news item, Enter opens it.

pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.services
import qs.components

Item {
    id: root

    property bool shown: false

    // "home" or a source key
    property string page: "home"
    // Home: selected tile (0–2) or 3 = "Update everything"
    property int selected: 0
    // Details: selected news item (-1 = none)
    property int newsSelected: -1

    readonly property var sources: [
        {
            key: "pacman",
            glyph: String.fromCodePoint(0xF0BAF),
            title: "Pacman",
            items: UpdateService.pacman,
            one: "package",
            many: "packages",
            error: UpdateService.pacmanError,
            warn: UpdateService.hasWarnings
        },
        {
            key: "flatpak",
            glyph: String.fromCodePoint(0xF324),
            title: "Flatpak",
            items: UpdateService.flatpak,
            one: "app",
            many: "apps",
            error: UpdateService.flatpakError,
            warn: false
        },
        {
            key: "shell",
            glyph: String.fromCodePoint(0xE795),
            title: "Shell",
            items: UpdateService.shell,
            one: "update",
            many: "updates",
            error: "",
            warn: false
        }
    ]
    readonly property var current: sources.find(s => s.key === page) ?? null

    implicitHeight: page === "home" ? home.implicitHeight : details.implicitHeight
    // The taller page: the popup window keeps this height so it isn't
    // resized (and redrawn by Hyprland) on every animation frame
    readonly property real maxHeight: Math.max(home.implicitHeight, details.implicitHeight)

    onShownChanged: if (shown) {
        page = "home";
        selected = Math.max(0, sources.findIndex(s => s.items.length > 0));
    }

    function countText(source) {
        if (source.error !== "")
            return source.error;
        const n = source.items.length;
        return n === 0 ? "Up to date" : `${n} ${n === 1 ? source.one : source.many}`;
    }

    function openDetails(index) {
        const s = sources[index];
        if (!s || s.items.length === 0)
            return;
        selected = index;
        newsSelected = -1;
        flick.contentY = 0;
        page = s.key;
    }

    function updateAll() {
        UpdateService.update("all");
    }

    function sizeText(bytes) {
        if (bytes <= 0)
            return "";
        const mb = bytes / 1048576;
        return mb >= 1024 ? `${(mb / 1024).toFixed(1)} GB to download` : `${Math.max(1, Math.round(mb))} MB to download`;
    }

    function ago(ms) {
        if (ms === 0)
            return "Not checked yet";
        const min = Math.floor((Date.now() - ms) / 60000);
        return min < 1 ? "Checked just now" : min < 60 ? `Checked ${min} min ago` : `Checked ${Math.floor(min / 60)} h ago`;
    }

    // Refreshes the "checked … ago" text while open
    property real now: Date.now()
    Timer {
        interval: 30000
        running: root.shown
        repeat: true
        onTriggered: root.now = Date.now()
    }

    // h/j/k/l work like the arrows everywhere
    function vimKey(key) {
        return ({
                [Qt.Key_H]: Qt.Key_Left,
                [Qt.Key_J]: Qt.Key_Down,
                [Qt.Key_K]: Qt.Key_Up,
                [Qt.Key_L]: Qt.Key_Right
            })[key] ?? key;
    }

    Keys.onPressed: event => {
        const shift = event.modifiers & Qt.ShiftModifier;
        const key = root.vimKey(event.key);
        if (root.page === "home") {
            switch (key) {
            case Qt.Key_Escape:
                UpdateService.popupOn = "";
                break;
            case Qt.Key_Right:
            case Qt.Key_Tab:
                root.selected = (root.selected + 1) % 4;
                break;
            case Qt.Key_Left:
            case Qt.Key_Backtab:
                root.selected = (root.selected + 3) % 4;
                break;
            case Qt.Key_Down:
                root.selected = 3;
                break;
            case Qt.Key_Up:
                if (root.selected === 3)
                    root.selected = 0;
                break;
            case Qt.Key_Return:
            case Qt.Key_Enter:
            case Qt.Key_Space:
                if (root.selected === 3)
                    root.updateAll();
                else
                    root.openDetails(root.selected);
                break;
            case Qt.Key_U:
                if (shift || root.selected === 3)
                    root.updateAll();
                else
                    UpdateService.update(root.sources[root.selected].key);
                break;
            case Qt.Key_R:
                UpdateService.check();
                break;
            case Qt.Key_1:
            case Qt.Key_2:
            case Qt.Key_3:
                root.openDetails(key - Qt.Key_1);
                break;
            default:
                return;
            }
        } else {
            const news = root.page === "pacman" ? UpdateService.news.length : 0;
            const step = 48;
            const maxY = Math.max(0, flick.contentHeight - flick.height);
            switch (key) {
            case Qt.Key_Escape:
            case Qt.Key_Backspace:
            case Qt.Key_Left:
                root.page = "home";
                break;
            case Qt.Key_U:
                UpdateService.update(root.page);
                break;
            case Qt.Key_Down:
                flick.contentY = Math.min(maxY, flick.contentY + step);
                break;
            case Qt.Key_Up:
                flick.contentY = Math.max(0, flick.contentY - step);
                break;
            case Qt.Key_PageDown:
                flick.contentY = Math.min(maxY, flick.contentY + flick.height * 0.9);
                break;
            case Qt.Key_PageUp:
                flick.contentY = Math.max(0, flick.contentY - flick.height * 0.9);
                break;
            case Qt.Key_Home:
                flick.contentY = 0;
                break;
            case Qt.Key_End:
                flick.contentY = maxY;
                break;
            case Qt.Key_Tab:
                if (news > 0)
                    root.newsSelected = (root.newsSelected + 1) % news;
                break;
            case Qt.Key_Backtab:
                if (news > 0)
                    root.newsSelected = (root.newsSelected - 1 + news) % news;
                break;
            case Qt.Key_Return:
            case Qt.Key_Enter:
                if (root.newsSelected >= 0 && root.newsSelected < news) {
                    Qt.openUrlExternally(UpdateService.news[root.newsSelected].link);
                    UpdateService.popupOn = "";
                }
                break;
            default:
                return;
            }
        }
        event.accepted = true;
    }

    // ================================================================ home

    ColumnLayout {
        id: home
        width: root.width
        x: root.page === "home" ? 0 : -root.width - 40
        opacity: root.page === "home" ? 1 : 0
        Behavior on x {
            NumberAnimation {
                duration: 160
                easing.type: Easing.OutCubic
            }
        }
        Behavior on opacity {
            NumberAnimation {
                duration: 120
            }
        }
        spacing: 14

        // Header
        RowLayout {
            Layout.fillWidth: true
            Text {
                Layout.fillWidth: true
                text: "Updates"
                color: Theme.text
                font.family: Theme.fontText
                font.pixelSize: Theme.fontSize + 3
                font.weight: Font.DemiBold
            }
            Text {
                text: UpdateService.running !== "" ? "Updating…" : UpdateService.checking ? "Checking…" : (void root.now, root.ago(UpdateService.lastCheck))
                color: Theme.textMuted
                font.family: Theme.fontText
                font.pixelSize: Theme.fontSize - 2
            }
            IconButton {
                icon: "refresh"
                size: 32
                enabled: !UpdateService.checking && UpdateService.running === ""
                onClicked: UpdateService.check()
                RotationAnimation on rotation {
                    running: UpdateService.checking
                    from: 0
                    to: 360
                    duration: 900
                    loops: Animation.Infinite
                    onStopped: parent.rotation = 0
                }
            }
        }

        // Tiles
        RowLayout {
            Layout.fillWidth: true
            spacing: 8

            Repeater {
                model: root.sources

                SourceTile {
                    required property var modelData
                    required property int index
                    source: modelData
                    selected: root.selected === index
                    onDetails: root.openDetails(index)
                    onUpdate: UpdateService.update(modelData.key)
                    onPicked: root.selected = index
                }
            }
        }

        // Update everything
        Rectangle {
            Layout.fillWidth: true
            implicitHeight: 44
            radius: 22
            readonly property bool can: UpdateService.total > 0 && UpdateService.running === ""
            opacity: can ? 1 : 0.45
            color: Qt.alpha(Theme.primary, allArea.containsMouse && can ? 0.34 : 0.22)
            border.width: root.selected === 3 ? 2 : 0
            border.color: Theme.primary

            RowLayout {
                anchors.centerIn: parent
                spacing: 8
                Icon {
                    text: "system_update_alt"
                    size: 20
                    color: Theme.primary
                }
                Text {
                    text: UpdateService.running === "all" ? "Updating…" : "Update everything"
                    color: Theme.primary
                    font.family: Theme.fontText
                    font.pixelSize: Theme.fontSize - 1
                    font.weight: Font.DemiBold
                }
            }
            MouseArea {
                id: allArea
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: parent.can ? Qt.PointingHandCursor : Qt.ArrowCursor
                onClicked: {
                    root.selected = 3;
                    root.updateAll();
                }
            }
        }

        // Key hints
        Flow {
            Layout.fillWidth: true
            spacing: 12
            KeyHint {
                keys: "←→ hl"
                label: "Select"
            }
            KeyHint {
                keys: "⏎"
                label: "Details"
            }
            KeyHint {
                keys: "U"
                label: "Update"
            }
            KeyHint {
                keys: "⇧U"
                label: "Everything"
            }
            KeyHint {
                keys: "R"
                label: "Check"
            }
            KeyHint {
                keys: "Esc"
                label: "Close"
            }
        }
    }

    // ================================================================ details

    ColumnLayout {
        id: details
        width: root.width
        x: root.page === "home" ? root.width + 40 : 0
        opacity: root.page === "home" ? 0 : 1
        Behavior on x {
            NumberAnimation {
                duration: 160
                easing.type: Easing.OutCubic
            }
        }
        Behavior on opacity {
            NumberAnimation {
                duration: 120
            }
        }
        spacing: 12

        // Header: back, title, update
        RowLayout {
            Layout.fillWidth: true
            spacing: 8
            IconButton {
                icon: "arrow_back"
                size: 32
                onClicked: root.page = "home"
            }
            Text {
                Layout.fillWidth: true
                text: root.current ? `${root.current.title} · ${root.countText(root.current)}` : ""
                elide: Text.ElideRight
                color: Theme.text
                font.family: Theme.fontText
                font.pixelSize: Theme.fontSize + 1
                font.weight: Font.DemiBold
            }
            ActionButton {
                text: UpdateService.running !== "" ? "Updating…" : "Update"
                icon: "system_update_alt"
                baseColor: Qt.alpha(Theme.primary, 0.22)
                hoverColor: Qt.alpha(Theme.primary, 0.34)
                textColor: Theme.primary
                opacity: UpdateService.running === "" ? 1 : 0.5
                onClicked: UpdateService.update(root.page)
            }
        }

        // Warnings (pacman only): rules, Arch news, .pacnew files
        Rectangle {
            Layout.fillWidth: true
            visible: root.page === "pacman" && (UpdateService.hasWarnings || UpdateService.pacnew.length > 0)
            implicitHeight: warnColumn.implicitHeight + 20
            radius: 16
            color: Qt.alpha(Theme.warningColor, 0.12)
            border.color: Qt.alpha(Theme.warningColor, 0.4)
            border.width: 1

            ColumnLayout {
                id: warnColumn
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.margins: 10
                spacing: 8

                Repeater {
                    model: UpdateService.warnings
                    WarningRow {
                        required property var modelData
                        glyph: "warning"
                        title: modelData.text
                        detail: modelData.packages.join(", ")
                    }
                }
                Repeater {
                    model: UpdateService.news
                    WarningRow {
                        required property var modelData
                        required property int index
                        glyph: "newspaper"
                        title: modelData.title
                        detail: "Arch news · " + Qt.formatDate(new Date(modelData.date), "MMM d") + "  ↗"
                        link: modelData.link
                        selected: root.newsSelected === index
                    }
                }
                WarningRow {
                    visible: UpdateService.pacnew.length > 0
                    glyph: "difference"
                    title: `${UpdateService.pacnew.length} .pacnew file${UpdateService.pacnew.length === 1 ? "" : "s"} to review`
                    detail: "sudo pacdiff -s"
                }
            }
        }

        // The list
        Flickable {
            id: flick
            Layout.fillWidth: true
            Layout.preferredHeight: Math.min(contentHeight, 340)
            contentHeight: list.implicitHeight
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            Behavior on contentY {
                NumberAnimation {
                    duration: 120
                }
            }

            QsScrollBar.vertical: QsScrollBar {}

            Column {
                id: list
                width: flick.width
                Repeater {
                    model: root.current?.items ?? []
                    ItemRow {
                        required property var modelData
                        required property int index
                        width: list.width - 10
                        item: modelData
                        kind: root.page
                        stripe: index
                    }
                }
            }
        }

        Text {
            visible: root.page === "pacman" && text !== ""
            text: [root.sizeText(UpdateService.downloadSize), `Highlighted: out less than ${Settings.get("updates.freshDays", 7)} days`].filter(x => x).join("  ·  ")
            color: Theme.textMuted
            font.family: Theme.fontText
            font.pixelSize: Theme.fontSize - 3
        }

        Flow {
            Layout.fillWidth: true
            spacing: 12
            KeyHint {
                keys: "Esc h"
                label: "Back"
            }
            KeyHint {
                keys: "U"
                label: "Update"
            }
            KeyHint {
                keys: "↑↓ jk"
                label: "Scroll"
            }
            KeyHint {
                visible: root.page === "pacman" && UpdateService.news.length > 0
                keys: "Tab ⏎"
                label: "Open news"
            }
        }
    }

    // ================================================================ parts

    component SourceTile: Rectangle {
        id: tile
        property var source
        property bool selected: false
        readonly property int count: source.items.length
        readonly property bool busy: UpdateService.running === source.key || UpdateService.running === "all"
        signal details
        signal update
        signal picked

        Layout.fillWidth: true
        Layout.preferredWidth: 1
        implicitHeight: 168
        radius: 20
        color: tileArea.containsMouse ? Theme.surfaceHigh : Theme.surface
        border.width: selected ? 2 : 0
        border.color: Theme.primary
        Behavior on color {
            ColorAnimation {
                duration: 150
            }
        }

        MouseArea {
            id: tileArea
            anchors.fill: parent
            hoverEnabled: true
            onClicked: tile.picked()
        }

        // Small warning mark
        Icon {
            visible: tile.source.warn && tile.count > 0
            anchors.top: parent.top
            anchors.right: parent.right
            anchors.margins: 10
            text: "warning"
            filled: true
            size: 18
            color: Theme.warningColor
        }

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 12
            spacing: 4

            Text {
                Layout.alignment: Qt.AlignHCenter
                Layout.topMargin: 4
                text: tile.source.glyph
                color: tile.count > 0 ? Theme.text : Theme.textMuted
                font.family: Theme.fontMono
                font.pixelSize: 44
            }
            Text {
                Layout.alignment: Qt.AlignHCenter
                text: tile.source.title
                color: Theme.text
                font.family: Theme.fontText
                font.pixelSize: Theme.fontSize - 1
                font.weight: Font.DemiBold
            }
            RowLayout {
                Layout.alignment: Qt.AlignHCenter
                spacing: 4
                Icon {
                    visible: tile.count === 0 && tile.source.error === ""
                    text: "check_circle"
                    size: 15
                    color: Theme.successColor
                }
                Text {
                    text: tile.busy ? "Updating…" : root.countText(tile.source)
                    color: tile.source.error !== "" ? Theme.error : Theme.textMuted
                    font.family: Theme.fontText
                    font.pixelSize: Theme.fontSize - 3
                }
            }
            Item {
                Layout.fillHeight: true
            }
            RowLayout {
                Layout.alignment: Qt.AlignHCenter
                visible: tile.count > 0
                spacing: 6
                ActionButton {
                    text: "Update"
                    size: 30
                    baseColor: Qt.alpha(Theme.primary, 0.22)
                    hoverColor: Qt.alpha(Theme.primary, 0.34)
                    textColor: Theme.primary
                    opacity: UpdateService.running === "" ? 1 : 0.5
                    onClicked: {
                        tile.picked();
                        tile.update();
                    }
                }
                ActionButton {
                    text: "Details"
                    size: 30
                    onClicked: tile.details()
                }
            }
        }
    }

    component WarningRow: RowLayout {
        id: warnRow
        property string glyph
        property string title
        property string detail
        property string link: ""
        property bool selected: false

        Layout.fillWidth: true
        spacing: 10

        Icon {
            Layout.alignment: Qt.AlignTop
            text: warnRow.glyph
            size: 18
            color: Theme.warningColor
        }
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 1
            Text {
                Layout.fillWidth: true
                text: warnRow.title
                wrapMode: Text.Wrap
                color: Theme.text
                font.family: Theme.fontText
                font.pixelSize: Theme.fontSize - 2
                font.weight: Font.Medium
                font.underline: warnRow.selected || linkHover.hovered
            }
            Text {
                Layout.fillWidth: true
                visible: text !== ""
                text: warnRow.detail
                elide: Text.ElideRight
                color: Theme.textMuted
                font.family: warnRow.glyph === "difference" ? Theme.fontMono : Theme.fontText
                font.pixelSize: Theme.fontSize - 4
            }
        }

        TapHandler {
            enabled: warnRow.link !== ""
            onTapped: {
                Qt.openUrlExternally(warnRow.link);
                UpdateService.popupOn = "";
            }
        }
        HoverHandler {
            id: linkHover
            enabled: warnRow.link !== ""
            cursorShape: Qt.PointingHandCursor
        }
    }

    // Name, then the versions right next to it (a fixed name column), on
    // alternating stripes so the eye keeps the line
    component ItemRow: Rectangle {
        id: row
        property var item
        property string kind
        property int stripe: 0

        implicitHeight: 32
        radius: 10
        color: rowHover.hovered ? Theme.surfaceHigh : stripe % 2 === 0 ? Theme.surface : "transparent"

        // How long the new version has been out (pacman build date); fresh
        // ones (less than updates.freshDays, default 7) are tinted
        readonly property real ageDays: (item.built ?? 0) > 0 ? (Date.now() - item.built) / 86400000 : -1
        readonly property bool fresh: ageDays >= 0 && ageDays < Settings.get("updates.freshDays", 7)

        // Major bumps stand out, patch/rebuild stay quiet
        readonly property color toColor: item.change === "major" ? Theme.warningColor : item.change === "minor" ? Theme.primary : Theme.textMuted

        HoverHandler {
            id: rowHover
        }

        // Room for both versions between the name column and the age badge;
        // long ones (git builds) are cut in the middle, and the shorter side
        // gives its spare room to the other
        readonly property real versionsRoom: row.width - 10 - row.width * 0.44 - 6 * 3 - arrowText.implicitWidth - (ageBadge.visible ? ageBadge.width + 8 : 0) - 8
        readonly property real fromWidth: fromText.implicitWidth + toText.implicitWidth <= versionsRoom ? fromText.implicitWidth : toText.implicitWidth < versionsRoom / 2 ? versionsRoom - toText.implicitWidth : Math.min(fromText.implicitWidth, versionsRoom / 2)

        Row {
            anchors.verticalCenter: parent.verticalCenter
            anchors.left: parent.left
            anchors.leftMargin: 10
            spacing: 6

            Item {
                width: row.width * 0.44
                height: nameText.implicitHeight
                Text {
                    id: nameText
                    width: parent.width - (warnIcon.visible ? warnIcon.width + 4 : 0)
                    text: row.item.name
                    elide: Text.ElideRight
                    color: Theme.text
                    font.family: Theme.fontText
                    font.pixelSize: Theme.fontSize - 2
                }
                Icon {
                    id: warnIcon
                    visible: row.item.warn === true
                    anchors.left: parent.left
                    anchors.leftMargin: Math.min(nameText.implicitWidth, nameText.width) + 4
                    anchors.verticalCenter: parent.verticalCenter
                    text: "warning"
                    filled: true
                    size: 15
                    color: Theme.warningColor
                }
            }
            Text {
                id: fromText
                visible: row.kind !== "shell"
                width: Math.max(0, row.fromWidth)
                elide: Text.ElideMiddle
                anchors.verticalCenter: parent.verticalCenter
                text: row.item.from ?? ""
                color: Theme.textMuted
                font.family: Theme.fontMono
                font.pixelSize: Theme.fontSize - 4
            }
            Text {
                id: arrowText
                visible: row.kind !== "shell"
                anchors.verticalCenter: parent.verticalCenter
                text: "→"
                color: Theme.textMuted
                font.family: Theme.fontText
                font.pixelSize: Theme.fontSize - 3
            }
            Text {
                id: toText
                width: Math.max(0, Math.min(implicitWidth, row.versionsRoom - (fromText.visible ? fromText.width : 0)))
                elide: Text.ElideMiddle
                anchors.verticalCenter: parent.verticalCenter
                text: row.kind === "shell" ? `${row.item.behind} commit${row.item.behind === 1 ? "" : "s"} behind` : (row.item.to ?? "")
                color: row.kind === "pacman" ? row.toColor : Theme.textMuted
                font.family: row.kind === "shell" ? Theme.fontText : Theme.fontMono
                font.pixelSize: Theme.fontSize - 4
                font.weight: row.item.change === "major" ? Font.Bold : Font.Normal
            }
        }

        Rectangle {
            id: ageBadge
            visible: row.ageDays >= 0
            anchors.right: parent.right
            anchors.rightMargin: 8
            anchors.verticalCenter: parent.verticalCenter
            implicitWidth: ageText.implicitWidth + 12
            implicitHeight: 20
            radius: 10
            color: row.fresh ? Qt.alpha(Theme.warningColor, 0.18) : "transparent"

            Text {
                id: ageText
                anchors.centerIn: parent
                text: row.ageDays < 1 ? "today" : `${Math.floor(row.ageDays)}d`
                color: row.fresh ? Theme.warningColor : Theme.textMuted
                font.family: Theme.fontText
                font.pixelSize: Theme.fontSize - 4
                font.weight: row.fresh ? Font.DemiBold : Font.Normal
            }
        }
    }
}
