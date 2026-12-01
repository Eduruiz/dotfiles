// Now playing in the bar: small cover + "Title • Artist".
// Left: open player (signal toggled). Middle: play/pause. Right: next.

import QtQuick
import Quickshell.Widgets
import qs.services

Item {
    id: root
    signal toggled

    readonly property var player: MediaService.player
    readonly property bool active: MediaService.hasTrack

    implicitWidth: content.implicitWidth
    implicitHeight: content.implicitHeight

    Row {
        id: content
        spacing: 8

        ClippingRectangle {
            anchors.verticalCenter: parent.verticalCenter
            width: Theme.iconSize + 2
            height: width
            radius: 6
            color: Theme.surfaceHigh

            Image {
                id: art
                anchors.fill: parent
                source: MediaService.artUrl
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                sourceSize.width: 64
                sourceSize.height: 64
                visible: status === Image.Ready
            }
            Icon {
                anchors.centerIn: parent
                visible: art.status !== Image.Ready
                text: root.player?.isPlaying ? "graphic_eq" : "music_note"
                size: Theme.iconSize - 4
                color: Theme.primary
            }
        }

        Text {
            anchors.verticalCenter: parent.verticalCenter
            width: Math.min(implicitWidth, 320)
            elide: Text.ElideRight
            text: {
                const p = root.player;
                if (!p)
                    return "";
                return p.trackArtist ? `${p.trackTitle} • ${p.trackArtist}` : p.trackTitle;
            }
            color: root.player?.isPlaying ? Theme.text : Theme.textMuted
            font.family: Theme.fontText
            font.pixelSize: Theme.fontSize - 1
        }
    }

    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton
        cursorShape: Qt.PointingHandCursor
        onClicked: mouse => {
            const p = root.player;
            if (mouse.button === Qt.LeftButton)
                root.toggled();
            else if (!p)
                return;
            else if (mouse.button === Qt.MiddleButton && p.canTogglePlaying)
                p.togglePlaying();
            else if (mouse.button === Qt.RightButton && p.canGoNext)
                p.next();
        }
    }
}
