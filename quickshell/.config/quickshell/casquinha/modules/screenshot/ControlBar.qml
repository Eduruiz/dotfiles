// Ported from lyne-dots (https://github.com/caioax/lyne-dots, GPL-3.0), adapted for casquinha.
pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import qs.services
import qs.components

// Card at the bottom center of the active monitor: mode switch, what is
// selected, actions, and the keys for the current state. It moves to the
// top while the selection covers its spot (and not the top one); in color
// mode it moves away from the cursor instead (see dodge())
Rectangle {
    id: root

    required property var screenshot

    readonly property int buttonSize: Theme.fontSizeIconSmall * 2
    // Clear of the shell bar, which is in the frozen image
    readonly property real edgeMargin: Theme.barReservedHeight + Theme.spacing * 2
    readonly property real bottomY: parent.height - height - edgeMargin
    readonly property real topY: edgeMargin
    readonly property bool atTop: mode === "color" ? colorAtTop : covers(bottomY) && !covers(topY)
    readonly property string mode: screenshot.mode
    readonly property bool selecting: screenshot.selectionWidth > 0 && screenshot.selectionHeight > 0
    readonly property string size: screenshot.realWidth + " × " + screenshot.realHeight

    // Plays the entry animation once the overlay is up
    property bool shown: false

    // Color mode: the card's spot, the card spot ("top" | "bottom" | "")
    // the cursor is in, the last one it left and when
    property bool colorAtTop: false
    property string cursorZone: ""
    property string leftZone: ""
    property real leftZoneAt: 0
    // Going from the old spot to the new one within this is going to the
    // card on purpose, so it stays and can be clicked
    readonly property int travelTime: Theme.animDurationLong * 3

    // Which card spot (with a margin around it) holds the point
    function zoneAt(x: real, y: real): string {
        const margin = Theme.spacing;
        if (x < root.x - margin || x > root.x + root.width + margin)
            return "";
        if (y >= root.topY - margin && y <= root.topY + root.height + margin)
            return "top";
        if (y >= root.bottomY - margin && y <= root.bottomY + root.height + margin)
            return "bottom";
        return "";
    }

    // Color mode: the cursor picks pixels under the card too, so the card
    // leaves when the cursor comes into it from the screen. Coming straight
    // from where it was (the cursor followed it) it stays
    function dodge() {
        const zone = zoneAt(root.screenshot.pickX, root.screenshot.pickY);
        if (zone === root.cursorZone)
            return;
        const here = root.colorAtTop ? "top" : "bottom";
        if (zone === here) {
            const followed = root.leftZone !== "" && root.leftZone !== here && Date.now() - root.leftZoneAt < root.travelTime;
            if (!followed)
                root.colorAtTop = !root.colorAtTop;
        }
        if (root.cursorZone !== "") {
            root.leftZone = root.cursorZone;
            root.leftZoneAt = Date.now();
        }
        root.cursorZone = zone;
    }

    Connections {
        target: root.screenshot
        enabled: root.mode === "color"

        function onPickXChanged() {
            root.dodge();
        }
        function onPickYChanged() {
            root.dodge();
        }
    }

    // Whether the selection overlaps the card placed at `cardY`
    function covers(cardY: real): bool {
        const s = root.screenshot;
        if (!root.selecting)
            return false;
        return root.x < s.selectionX + s.selectionWidth && root.x + root.width > s.selectionX && cardY < s.selectionY + s.selectionHeight && cardY + root.height > s.selectionY;
    }

    Component.onCompleted: shown = true

    x: Math.round((parent.width - width) / 2)
    y: atTop ? topY : bottomY
    implicitWidth: content.implicitWidth + Theme.padding * 4
    implicitHeight: content.implicitHeight + Theme.padding * 4
    radius: Theme.radiusLarge
    color: Theme.backgroundColor
    border.width: 1
    border.color: Theme.surface2Color

    scale: shown ? 1 : Theme.animPopupFromScale
    opacity: shown ? 1 : 0

    Behavior on y {
        NumberAnimation {
            duration: Theme.animDuration
            easing.type: Easing.OutCubic
        }
    }
    Behavior on scale {
        NumberAnimation {
            duration: Theme.animDuration
            easing.type: Theme.animPopupEasing
        }
    }
    Behavior on opacity {
        NumberAnimation {
            duration: Theme.animDurationShort
        }
    }

    // Presses on the card must not reach the overlay (a new region)
    MouseArea {
        anchors.fill: parent
    }

    // Record mode on/off buttons
    component Toggle: ActionButton {
        property bool on: false
        size: root.buttonSize
        visible: root.screenshot.recordMode
        baseColor: on ? Qt.alpha(Theme.accentColor, 0.25) : Theme.surface1Color
        textColor: on ? Theme.accentColor : Theme.subtextColor
    }

    component Divider: Rectangle {
        Layout.preferredWidth: 1
        Layout.preferredHeight: root.buttonSize * 2 / 3
        color: Theme.surface2Color
    }

    ColumnLayout {
        id: content

        anchors.centerIn: parent
        spacing: Theme.padding * 2

        RowLayout {
            spacing: Theme.spacing

            // casquinha: Screenshot ⇄ Record (V)
            SegmentedControl {
                Layout.fillWidth: false
                Layout.preferredWidth: Theme.fontSizeNormal * 6 * 2
                implicitHeight: root.buttonSize
                options: [
                    {
                        label: I18n.tr("Shot"),
                        icon: "photo_camera"
                    },
                    {
                        label: I18n.tr("Record"),
                        icon: "videocam"
                    }
                ]
                currentIndex: root.screenshot.recordMode ? 1 : 0
                onSelected: index => {
                    if ((index === 1) !== root.screenshot.recordMode)
                        root.screenshot.toggleRecordMode();
                }
            }

            Divider {}

            SegmentedControl {
                Layout.fillWidth: false
                Layout.preferredWidth: Theme.fontSizeNormal * 6 * options.length
                implicitHeight: root.buttonSize
                options: root.screenshot.modes.map(mode => ({
                            label: root.screenshot.modeLabels[mode],
                            icon: root.screenshot.modeIcons[mode]
                        }))
                currentIndex: root.screenshot.modes.indexOf(root.mode)
                onSelected: index => root.screenshot.setMode(root.screenshot.modes[index])
            }

            Divider {}

            // Color mode: swatch + value
            Rectangle {
                visible: root.mode === "color"
                Layout.preferredWidth: Theme.fontSizeSmall
                Layout.preferredHeight: Theme.fontSizeSmall
                radius: Theme.radiusSmall / 2
                color: root.screenshot.pickedColor
                border.width: 1
                border.color: Theme.surface2Color
            }

            // What is selected; a fixed minimum so the card doesn't jump
            // while a region is drawn
            ColumnLayout {
                Layout.minimumWidth: Theme.fontSizeSmall * 9
                Layout.maximumWidth: Theme.fontSizeSmall * 18
                spacing: 0

                Text {
                    Layout.fillWidth: true
                    text: {
                        switch (root.mode) {
                        case "window":
                            return root.selecting ? root.screenshot.selectedWindowClass || root.screenshot.selectedWindowTitle : I18n.tr("No window");
                        case "screen":
                            return root.screenshot.hyprlandMonitor?.name ?? I18n.tr("Screen");
                        case "color":
                            return root.screenshot.pickX >= 0 ? root.screenshot.pickedText : I18n.tr("No color");
                        default:
                            return root.selecting ? root.size : I18n.tr("No region");
                        }
                    }
                    elide: Text.ElideRight
                    horizontalAlignment: Text.AlignHCenter
                    font.family: Theme.font
                    font.pixelSize: Theme.fontSizeSmall
                    font.bold: true
                    color: root.selecting || root.mode === "color" ? Theme.textColor : Theme.subtextColor
                }

                Text {
                    Layout.fillWidth: true
                    visible: (root.mode === "window" || root.mode === "screen") && root.selecting
                    text: root.size
                    horizontalAlignment: Text.AlignHCenter
                    font.family: Theme.font
                    font.pixelSize: Theme.fontSizeSmall
                    color: Theme.subtextColor
                }
            }

            Divider {}

            // Record mode: system audio, microphone, stickers
            Toggle {
                icon: on ? "volume_up" : "volume_off"
                on: RecordService.audio
                onClicked: RecordService.setAudio(!on)
            }
            Toggle {
                icon: on ? "mic" : "mic_off"
                on: RecordService.mic
                onClicked: RecordService.setMic(!on)
            }
            Toggle {
                icon: "add_reaction"
                text: StickerService.placed.length > 0 ? String(StickerService.placed.length) : ""
                on: root.screenshot.stickerPickerOpen || StickerService.placed.length > 0
                onClicked: root.screenshot.stickerPickerOpen = !root.screenshot.stickerPickerOpen
            }

            Divider {
                visible: root.screenshot.recordMode
            }

            // Record mode: profile (Q), fps and quality of each in Settings
            SegmentedControl {
                visible: root.screenshot.recordMode
                Layout.fillWidth: false
                Layout.preferredWidth: Theme.fontSizeNormal * 6 * 2
                implicitHeight: root.buttonSize
                options: [
                    {
                        label: I18n.tr("Light"),
                        icon: "eco"
                    },
                    {
                        label: I18n.tr("Smooth"),
                        icon: "high_quality"
                    }
                ]
                currentIndex: RecordService.profile === "light" ? 0 : 1
                onSelected: index => RecordService.setProfile(index === 0 ? "light" : "smooth")
            }

            Divider {
                visible: root.screenshot.recordMode
            }

            ActionButton {
                visible: root.screenshot.recordMode
                icon: "fiber_manual_record"
                text: RecordService.countdownSeconds > 0 ? I18n.tr("Record") + ` · ${RecordService.countdownSeconds} s` : I18n.tr("Record")
                size: root.buttonSize
                enabled: root.screenshot.canConfirm
                opacity: enabled ? 1 : 0.4
                baseColor: Theme.errorColor
                hoverColor: Qt.lighter(Theme.errorColor, 1.1)
                textColor: Theme.textReverseColor
                onClicked: root.screenshot.confirmSelection()
            }

            ActionButton {
                visible: !root.screenshot.recordMode
                icon: root.mode === "color" ? "content_copy" : "check"
                text: root.mode === "color" ? I18n.tr("Copy") : I18n.tr("Capture")
                size: root.buttonSize
                enabled: root.screenshot.canConfirm
                opacity: enabled ? 1 : 0.4
                baseColor: Theme.accentColor
                hoverColor: Qt.lighter(Theme.accentColor, 1.1)
                textColor: Theme.textReverseColor
                onClicked: root.screenshot.confirmSelection()
            }

            ActionButton {
                icon: "edit"
                text: I18n.tr("Edit")
                visible: !root.screenshot.recordMode
                size: root.buttonSize
                enabled: root.screenshot.canConfirm && root.mode !== "color"
                opacity: enabled ? 1 : 0.4
                onClicked: root.screenshot.editSelection()
            }

            // OCR, while tesseract is installed
            ActionButton {
                visible: root.screenshot.ocrAvailable && root.mode !== "color" && !root.screenshot.recordMode
                icon: "text_fields"
                text: I18n.tr("Text")
                size: root.buttonSize
                enabled: root.screenshot.canConfirm
                opacity: enabled ? 1 : 0.4
                onClicked: root.screenshot.copyText()
            }

            ActionButton {
                visible: root.mode === "region"
                icon: "restart_alt"
                size: root.buttonSize
                enabled: root.screenshot.hasSelection
                opacity: enabled ? 1 : 0.4
                onClicked: root.screenshot.resetSelection()
            }

            ActionButton {
                icon: "close"
                size: root.buttonSize
                baseColor: Qt.alpha(Theme.errorColor, 0)
                hoverColor: Qt.alpha(Theme.errorColor, 0.2)
                textColor: Theme.subtextColor
                hoverTextColor: Theme.errorColor
                onClicked: root.screenshot.cancelCapture()
            }
        }

        // Keys for the current state
        RowLayout {
            Layout.alignment: Qt.AlignHCenter
            visible: Theme.screenshotHints
            spacing: Theme.spacing * 2

            Repeater {
                model: {
                    const hints = [];
                    if (root.mode === "region" && !root.screenshot.hasSelection)
                        hints.push(["drag", I18n.trc("key hint", "select")]);
                    if (root.mode === "window")
                        hints.push(["click", I18n.trc("key hint", "pick")]);
                    if (root.mode === "color")
                        hints.push(["click", I18n.trc("key hint", "copy")], ["←↑↓→", I18n.trc("key hint", "move")], ["shift", "×10"]);
                    else if (root.screenshot.recordMode && root.screenshot.canConfirm)
                        hints.push(["⏎", I18n.trc("key hint", "record")]);
                    else if (root.screenshot.canConfirm)
                        hints.push(["⏎", I18n.trc("key hint", "capture")], ["E", I18n.trc("key hint", "edit")]);
                    if (root.screenshot.recordMode)
                        hints.push(["A M", I18n.trc("key hint", "audio · mic")], ["G", I18n.trc("key hint", "stickers")], ["Q", `${RecordService.fps} fps`]);
                    if (!root.screenshot.recordMode && root.mode !== "color" && root.screenshot.canConfirm && root.screenshot.ocrAvailable)
                        hints.push(["T", I18n.trc("key hint", "text")]);
                    if (root.mode === "region" && root.screenshot.hasSelection)
                        hints.push(["←↑↓→", I18n.trc("key hint", "move")], ["ctrl", I18n.trc("key hint", "resize")], ["shift", "×10"]);
                    else
                        hints.push([root.screenshot.recordMode ? "R W S" : "R W S C", I18n.trc("key hint", "mode")]);
                    hints.push(["V", root.screenshot.recordMode ? I18n.trc("key hint", "screenshot") : I18n.trc("key hint", "record")]);
                    hints.push(["esc", I18n.trc("key hint", "cancel")]);
                    return hints;
                }

                KeyHint {
                    required property var modelData

                    keys: modelData[0]
                    label: modelData[1]
                }
            }
        }
    }
}
