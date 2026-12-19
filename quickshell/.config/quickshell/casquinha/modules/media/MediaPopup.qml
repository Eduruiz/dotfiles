// Expanded player (opens when clicking the media island).
//
// Personality (ideas from ii and lyne-dots):
// - blurred cover background + tinted overlay
// - colors adapted to the cover (ColorQuantizer → dominant color → accent)
// - audio visualizer (cava) at the bottom while playing
// - animated wavy progress
// - open/close animation (slide + scale + fade)
//
// Keyboard: Space play/pause, ←/→ (h/l) seek 5 s (Shift: 30 s), ↑/↓ (k/j)
// volume, N/P next/previous, S shuffle, R repeat, Tab next player, Esc close.

import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import Quickshell
import Quickshell.Hyprland
import Quickshell.Widgets
import Quickshell.Services.Mpris
import qs.services
import qs.components

PopupWindow {
    id: popup

    property bool open: false
    property var barWindow
    property Item anchorItem

    readonly property var player: MediaService.player
    readonly property bool shown: open && MediaService.hasTrack
    readonly property int shadowPad: 14

    anchor.window: barWindow
    anchor.item: anchorItem
    anchor.edges: Edges.Bottom
    anchor.gravity: Edges.Bottom
    anchor.margins.top: 2

    // Stays visible until the exit animation finishes.
    visible: shown || card.opacity > 0.01
    implicitWidth: 520 + shadowPad * 2
    implicitHeight: card.implicitHeight + shadowPad * 2
    color: "transparent"

    HyprlandFocusGrab {
        windows: [popup]
        active: popup.shown
        onCleared: MediaService.popupOn = ""
    }

    // ---- Colors taken from the cover ----
    ColorQuantizer {
        id: quant
        source: MediaService.artUrl
        depth: 0
        rescaleSize: 1
    }
    readonly property bool hasArt: cover.status === Image.Ready
    readonly property color artColor: hasArt && quant.colors.length > 0 ? quant.colors[0] : Theme.primary
    readonly property real hue: artColor.hslHue >= 0 ? artColor.hslHue : Theme.primary.hslHue
    readonly property real sat: Math.max(0.35, Math.min(0.75, artColor.hslSaturation))

    // Behavior only works on Item (on PopupWindow/QtObject it crashes Quickshell).
    Item {
        id: pal
        // Targets computed from the cover; the "visible" colors animate towards them.
        // (a Behavior on a custom property crashes this Quickshell/Qt build,
        // so the transition uses explicit animations.)
        readonly property color targetAccent: Qt.hsla(popup.hue, popup.sat, 0.76, 1)
        readonly property color targetOnAccent: Qt.hsla(popup.hue, popup.sat, 0.14, 1)
        readonly property color targetTint: Qt.hsla(popup.hue, popup.sat * 0.5, 0.10, 1)
        // Plain values (not bindings), set once and then only animated: a binding
        // would snap to each target and fight the animation.
        property color accent: "transparent"
        property color accentFg: "transparent" // not "onAccent": on+Capital reads as a signal handler
        property color tint: "transparent"
        Component.onCompleted: {
            accent = targetAccent;
            accentFg = targetOnAccent;
            tint = targetTint;
        }

        onTargetAccentChanged: {
            accentAnim.to = targetAccent;
            accentAnim.restart();
        }
        onTargetOnAccentChanged: {
            onAccentAnim.to = targetOnAccent;
            onAccentAnim.restart();
        }
        onTargetTintChanged: {
            tintAnim.to = targetTint;
            tintAnim.restart();
        }
        ColorAnimation {
            id: accentAnim
            target: pal
            property: "accent"
            duration: 500
        }
        ColorAnimation {
            id: onAccentAnim
            target: pal
            property: "accentFg"
            duration: 500
        }
        ColorAnimation {
            id: tintAnim
            target: pal
            property: "tint"
            duration: 500
        }
    }

    // ---- Keyboard ----
    function handleKey(event) {
        const p = player;
        const key = ({
                [Qt.Key_H]: Qt.Key_Left,
                [Qt.Key_J]: Qt.Key_Down,
                [Qt.Key_K]: Qt.Key_Up,
                [Qt.Key_L]: Qt.Key_Right
            })[event.key] ?? event.key;
        const step = (event.modifiers & Qt.ShiftModifier) ? 30 : 5;
        switch (key) {
        case Qt.Key_Escape:
            MediaService.popupOn = "";
            break;
        case Qt.Key_Space:
            if (p?.canTogglePlaying)
                p.togglePlaying();
            break;
        case Qt.Key_Left:
        case Qt.Key_Right:
            if (p?.canSeek && p.lengthSupported) {
                const to = p.position + (key === Qt.Key_Right ? step : -step);
                p.position = Math.max(0, Math.min(p.length - 1, to));
            }
            break;
        case Qt.Key_Up:
        case Qt.Key_Down:
            if (MediaService.volumeAvailable)
                MediaService.setVolume(Math.max(0, Math.min(1, MediaService.volume + (key === Qt.Key_Up ? 0.05 : -0.05))));
            break;
        case Qt.Key_N:
            if (p?.canGoNext)
                p.next();
            break;
        case Qt.Key_P:
            if (p?.canGoPrevious)
                p.previous();
            break;
        case Qt.Key_S:
            if (p?.shuffleSupported)
                p.shuffle = !p.shuffle;
            break;
        case Qt.Key_R:
            if (p?.loopSupported)
                p.loopState = p.loopState === MprisLoopState.None ? MprisLoopState.Playlist : p.loopState === MprisLoopState.Playlist ? MprisLoopState.Track : MprisLoopState.None;
            break;
        case Qt.Key_Tab:
        case Qt.Key_Backtab:
            {
                const list = MediaService.players;
                if (list.length > 1) {
                    const i = list.indexOf(p);
                    const d = key === Qt.Key_Tab ? 1 : -1;
                    MediaService.select(list[(i + d + list.length) % list.length]);
                }
            }
            break;
        default:
            return;
        }
        event.accepted = true;
    }

    // ---- Visualizer only while open and playing ----
    readonly property bool wantCava: shown && (player?.isPlaying ?? false)
    property bool holdingCava: false
    onWantCavaChanged: {
        if (wantCava && !holdingCava) {
            Cava.acquire();
            holdingCava = true;
        } else if (!wantCava && holdingCava) {
            Cava.release();
            holdingCava = false;
        }
    }
    Component.onDestruction: if (holdingCava)
        Cava.release()

    ClippingRectangle {
        id: card
        x: popup.shadowPad
        y: popup.shadowPad + (popup.shown ? 0 : -14)
        Behavior on y {
            NumberAnimation {
                duration: 260
                easing.type: Easing.OutCubic
            }
        }
        width: 520
        implicitHeight: content.implicitHeight + 36
        height: implicitHeight
        radius: 22
        color: pal.tint
        border.color: Qt.alpha(pal.accent, 0.25)
        border.width: 1

        focus: popup.shown
        Keys.onPressed: event => popup.handleKey(event)

        // Enter/exit animation
        opacity: popup.shown ? 1 : 0
        scale: popup.shown ? 1 : 0.94
        transformOrigin: Item.Top
        Behavior on opacity {
            NumberAnimation {
                duration: 200
            }
        }
        Behavior on scale {
            NumberAnimation {
                duration: 280
                easing.type: Easing.OutBack
            }
        }

        // Background: blurred cover
        Image {
            anchors.fill: parent
            source: MediaService.artUrl
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            visible: popup.hasArt
            layer.enabled: true
            layer.effect: MultiEffect {
                blurEnabled: true
                blur: 1.0
                blurMax: 64
                saturation: 0.25
            }
        }
        // Tinted overlay to keep contrast
        Rectangle {
            anchors.fill: parent
            gradient: Gradient {
                GradientStop {
                    position: 0.0
                    color: Qt.alpha(pal.tint, 0.62)
                }
                GradientStop {
                    position: 1.0
                    color: Qt.alpha(pal.tint, 0.88)
                }
            }
        }

        // Visualizer at the bottom
        Row {
            id: viz
            anchors.bottom: parent.bottom
            anchors.left: parent.left
            anchors.right: parent.right
            height: 70
            spacing: 2
            opacity: popup.wantCava ? 0.35 : 0
            Behavior on opacity {
                NumberAnimation {
                    duration: 400
                }
            }

            Repeater {
                model: Cava.bars.length
                Rectangle {
                    required property int index
                    anchors.bottom: parent.bottom
                    width: (viz.width - viz.spacing * (Cava.bars.length - 1)) / Cava.bars.length
                    height: Math.max(2, (Cava.bars[index] ?? 0) * viz.height)
                    radius: width / 2
                    color: pal.accent
                }
            }
        }

        ColumnLayout {
            id: content
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.margins: 18
            spacing: 14

            // ---- Header: app + player switcher ----
            RowLayout {
                Layout.fillWidth: true
                spacing: 8

                Rectangle {
                    height: 26
                    width: appRow.implicitWidth + 18
                    radius: 13
                    color: Qt.alpha(pal.accent, 0.16)
                    Row {
                        id: appRow
                        anchors.centerIn: parent
                        spacing: 6
                        IconImage {
                            anchors.verticalCenter: parent.verticalCenter
                            implicitSize: 14
                            readonly property var entry: DesktopEntries.byId(popup.player?.desktopEntry ?? "")
                            source: entry ? Quickshell.iconPath(entry.icon, true) : ""
                            visible: source != ""
                        }
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: popup.player?.identity ?? ""
                            color: pal.accent
                            font.family: Theme.fontText
                            font.pixelSize: Theme.fontSize - 3
                            font.weight: Font.Medium
                        }
                    }
                }

                Item {
                    Layout.fillWidth: true
                }

                Repeater {
                    model: MediaService.players.length > 1 ? MediaService.players : []
                    Rectangle {
                        required property var modelData
                        readonly property bool current: modelData === popup.player
                        height: 26
                        width: 26
                        radius: 13
                        color: current ? pal.accent : Qt.alpha(pal.accent, 0.16)
                        Icon {
                            anchors.centerIn: parent
                            text: parent.modelData.isPlaying ? "graphic_eq" : "music_note"
                            size: 15
                            color: parent.current ? pal.accentFg : pal.accent
                        }
                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: MediaService.select(parent.modelData)
                        }
                    }
                }
            }

            // ---- Cover + info ----
            RowLayout {
                Layout.fillWidth: true
                spacing: 18

                Item {
                    Layout.preferredWidth: 136
                    Layout.preferredHeight: 136

                    // Cover shadow
                    RectangularShadow {
                        anchors.fill: coverBox
                        radius: coverBox.radius
                        blur: 24
                        spread: 0
                        offset.y: 6
                        color: Qt.alpha("black", 0.45)
                    }

                    ClippingRectangle {
                        id: coverBox
                        anchors.fill: parent
                        radius: 16
                        color: Qt.alpha(pal.accent, 0.12)

                        Image {
                            id: cover
                            anchors.fill: parent
                            source: MediaService.artUrl
                            fillMode: Image.PreserveAspectCrop
                            asynchronous: true
                            visible: status === Image.Ready
                        }
                        Icon {
                            anchors.centerIn: parent
                            visible: cover.status !== Image.Ready
                            text: "album"
                            size: 56
                            color: pal.accent
                        }
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.alignment: Qt.AlignVCenter
                    spacing: 4

                    Text {
                        Layout.fillWidth: true
                        text: popup.player?.trackTitle ?? ""
                        elide: Text.ElideRight
                        maximumLineCount: 2
                        wrapMode: Text.Wrap
                        color: Theme.text
                        font.family: Theme.fontText
                        font.pixelSize: Theme.fontSize + 6
                        font.weight: Font.Bold
                        lineHeight: 0.95
                    }
                    Text {
                        Layout.fillWidth: true
                        text: popup.player?.trackArtist ?? ""
                        elide: Text.ElideRight
                        color: Qt.alpha(Theme.text, 0.85)
                        font.family: Theme.fontText
                        font.pixelSize: Theme.fontSize
                    }
                    Text {
                        Layout.fillWidth: true
                        visible: text !== ""
                        text: popup.player?.trackAlbum ?? ""
                        elide: Text.ElideRight
                        color: pal.accent
                        font.family: Theme.fontText
                        font.pixelSize: Theme.fontSize - 2
                        font.weight: Font.Medium
                    }
                }
            }

            // ---- Progress ----
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 2
                visible: popup.player?.lengthSupported ?? false

                WavyProgress {
                    Layout.fillWidth: true
                    playing: popup.player?.isPlaying ?? false
                    seekable: popup.player?.canSeek ?? false
                    color: pal.accent
                    trackColor: Qt.alpha(Theme.text, 0.2)
                    value: (popup.player?.length ?? 0) > 0 ? popup.player.position / popup.player.length : 0
                    onMoved: v => popup.player.position = v * popup.player.length
                }
                RowLayout {
                    Layout.fillWidth: true
                    Text {
                        text: MediaService.formatTime(popup.player?.position ?? 0)
                        color: Qt.alpha(Theme.text, 0.7)
                        font.family: Theme.fontText
                        font.pixelSize: Theme.fontSize - 4
                        font.features: {
                            "tnum": 1
                        }
                    }
                    Item {
                        Layout.fillWidth: true
                    }
                    Text {
                        text: MediaService.formatTime(popup.player?.length ?? 0)
                        color: Qt.alpha(Theme.text, 0.7)
                        font.family: Theme.fontText
                        font.pixelSize: Theme.fontSize - 4
                        font.features: {
                            "tnum": 1
                        }
                    }
                }
            }

            // ---- Controls + volume ----
            RowLayout {
                Layout.fillWidth: true
                spacing: 6

                IconButton {
                    icon: "shuffle"
                    visible: popup.player?.shuffleSupported ?? false
                    active: popup.player?.shuffle ?? false
                    activeColor: Qt.alpha(pal.accent, 0.25)
                    activeIconColor: pal.accent
                    hoverColor: Qt.alpha(Theme.text, 0.1)
                    onClicked: popup.player.shuffle = !popup.player.shuffle
                }
                IconButton {
                    icon: "skip_previous"
                    size: 40
                    enabled: popup.player?.canGoPrevious ?? false
                    hoverColor: Qt.alpha(Theme.text, 0.1)
                    onClicked: popup.player.previous()
                }
                IconButton {
                    icon: popup.player?.isPlaying ? "pause" : "play_arrow"
                    accent: true
                    size: 54
                    accentColor: pal.accent
                    accentIconColor: pal.accentFg
                    enabled: popup.player?.canTogglePlaying ?? false
                    onClicked: popup.player.togglePlaying()
                }
                IconButton {
                    icon: "skip_next"
                    size: 40
                    enabled: popup.player?.canGoNext ?? false
                    hoverColor: Qt.alpha(Theme.text, 0.1)
                    onClicked: popup.player.next()
                }
                IconButton {
                    readonly property int loop: popup.player?.loopState ?? MprisLoopState.None
                    icon: loop === MprisLoopState.Track ? "repeat_one" : "repeat"
                    visible: popup.player?.loopSupported ?? false
                    active: loop !== MprisLoopState.None
                    activeColor: Qt.alpha(pal.accent, 0.25)
                    activeIconColor: pal.accent
                    hoverColor: Qt.alpha(Theme.text, 0.1)
                    onClicked: popup.player.loopState = loop === MprisLoopState.None ? MprisLoopState.Playlist : loop === MprisLoopState.Playlist ? MprisLoopState.Track : MprisLoopState.None
                }

                Item {
                    Layout.fillWidth: true
                }

                Row {
                    visible: MediaService.volumeAvailable
                    spacing: 8
                    Layout.alignment: Qt.AlignVCenter
                    Icon {
                        anchors.verticalCenter: parent.verticalCenter
                        text: MediaService.volume > 0.5 ? "volume_up" : MediaService.volume > 0 ? "volume_down" : "volume_off"
                        size: 18
                        color: Qt.alpha(Theme.text, 0.8)
                    }
                    LineSlider {
                        anchors.verticalCenter: parent.verticalCenter
                        width: 100
                        fillColor: pal.accent
                        value: MediaService.volume
                        onMoved: v => MediaService.setVolume(v)
                    }
                }
            }

            // ---- Key hints (quiet, over the visualizer) ----
            // Wrapped in a full-width Item so a row wider than the card (more
            // hints with several players) can't stretch the whole layout
            Item {
                Layout.fillWidth: true
                implicitHeight: hints.implicitHeight

                Row {
                    id: hints
                    anchors.horizontalCenter: parent.horizontalCenter
                    spacing: 12
                    opacity: 0.75

                    Repeater {
                        model: [["Space", "Play"], ["←→ hl", "Seek"], ["↑↓ kj", "Volume"], ["N P", "Skip"], ["S R", "Modes"]].concat(MediaService.players.length > 1 ? [["Tab", "Player"]] : [])
                        Row {
                            required property var modelData
                            spacing: 5
                            Rectangle {
                                anchors.verticalCenter: parent.verticalCenter
                                width: keyLabel.implicitWidth + 10
                                height: keyLabel.implicitHeight + 4
                                radius: 6
                                color: Qt.alpha(pal.accent, 0.16)
                                Text {
                                    id: keyLabel
                                    anchors.centerIn: parent
                                    text: parent.parent.modelData[0]
                                    color: pal.accent
                                    font.family: Theme.fontText
                                    font.pixelSize: Theme.fontSize - 5
                                    font.weight: Font.Bold
                                }
                            }
                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: parent.modelData[1]
                                color: Qt.alpha(Theme.text, 0.7)
                                font.family: Theme.fontText
                                font.pixelSize: Theme.fontSize - 5
                            }
                        }
                    }
                }
            }
        }
    }
}
