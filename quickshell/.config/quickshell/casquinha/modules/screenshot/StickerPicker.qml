// Record mode: the images in the stickers folder, above the control bar.
// A click places one in the middle of the selection (or of the screen).

pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.services
import qs.components

Rectangle {
    id: root

    required property var screenshot
    required property string screenName

    implicitWidth: 560
    implicitHeight: content.implicitHeight + 28
    radius: Theme.radiusLarge
    color: Theme.backgroundColor
    border.width: 1
    border.color: Theme.surface2Color

    // Presses here must not start a new region
    MouseArea {
        anchors.fill: parent
    }

    function place(path: string): void {
        const s = root.screenshot;
        const has = s.selectionWidth > 0 && s.selectionHeight > 0;
        const cx = has ? s.selectionX + s.selectionWidth / 2 : parent.width / 2;
        const cy = has ? s.selectionY + s.selectionHeight / 2 : parent.height / 2;
        StickerService.add(path, root.screenName, cx, cy);
    }

    ColumnLayout {
        id: content
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.margins: 14
        spacing: 10

        RowLayout {
            Layout.fillWidth: true
            Text {
                Layout.fillWidth: true
                text: "Stickers"
                color: Theme.text
                font.family: Theme.fontText
                font.pixelSize: Theme.fontSize - 1
                font.weight: Font.DemiBold
            }
            Text {
                text: "drag · scroll to resize"
                color: Theme.textMuted
                font.family: Theme.fontText
                font.pixelSize: Theme.fontSize - 4
            }
            ActionButton {
                icon: "folder_open"
                size: 30
                onClicked: {
                    StickerService.openFolder();
                    root.screenshot.cancelCapture();
                }
            }
        }

        Text {
            Layout.fillWidth: true
            visible: StickerService.images.length === 0
            wrapMode: Text.Wrap
            text: `No images yet: put PNGs or GIFs in ${StickerService.folder.replace(Quickshell.env("HOME"), "~")} (the folder button opens it).`
            color: Theme.textMuted
            font.family: Theme.fontText
            font.pixelSize: Theme.fontSize - 3
        }

        GridLayout {
            Layout.fillWidth: true
            visible: StickerService.images.length > 0
            columns: 6
            columnSpacing: 8
            rowSpacing: 8

            Repeater {
                model: StickerService.images

                Rectangle {
                    id: thumb
                    required property string modelData
                    Layout.preferredWidth: 80
                    Layout.preferredHeight: 80
                    radius: 12
                    color: thumbHover.hovered ? Theme.surfaceHigh : Theme.surface

                    Image {
                        anchors.fill: parent
                        anchors.margins: 8
                        source: "file://" + thumb.modelData
                        sourceSize: Qt.size(128, 128)
                        fillMode: Image.PreserveAspectFit
                        asynchronous: true
                    }
                    HoverHandler {
                        id: thumbHover
                        cursorShape: Qt.PointingHandCursor
                    }
                    TapHandler {
                        onTapped: root.place(thumb.modelData)
                    }
                }
            }
        }
    }
}
