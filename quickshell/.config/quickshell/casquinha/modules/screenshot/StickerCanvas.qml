// Stickers placed on one monitor (StickerService). Editable in the screenshot
// tool's Record mode: drag to move, scroll or the corner handle to resize,
// X to remove. While recording they are only drawn (click-through window).

pragma ComponentBehavior: Bound

import QtQuick
import qs.services
import qs.components

Item {
    id: root

    required property string screenName
    property bool editable: false

    Repeater {
        model: StickerService.onScreen(root.screenName)

        Item {
            id: sticker
            required property var modelData

            x: modelData.x
            y: modelData.y
            width: modelData.width
            height: img.implicitWidth > 0 ? width * img.implicitHeight / img.implicitWidth : width

            AnimatedImage {
                id: img
                anchors.fill: parent
                source: "file://" + sticker.modelData.path
                fillMode: Image.PreserveAspectFit
                playing: true
                smooth: true
            }

            // Editing chrome (never recorded: gone once recording starts)
            Rectangle {
                anchors.fill: parent
                anchors.margins: -4
                visible: root.editable && (hover.hovered || drag.active)
                color: "transparent"
                radius: 8
                border.width: 2
                border.color: Theme.primary
            }

            HoverHandler {
                id: hover
                enabled: root.editable
                cursorShape: drag.active ? Qt.ClosedHandCursor : Qt.OpenHandCursor
            }
            DragHandler {
                id: drag
                enabled: root.editable
                onActiveChanged: if (!active)
                    StickerService.update(sticker.modelData.id, {
                        x: sticker.x,
                        y: sticker.y
                    })
            }
            WheelHandler {
                enabled: root.editable
                onWheel: event => {
                    const w = Math.max(48, Math.min(1200, sticker.width * (event.angleDelta.y > 0 ? 1.1 : 1 / 1.1)));
                    const cx = sticker.x + sticker.width / 2;
                    const cy = sticker.y + sticker.height / 2;
                    const h = sticker.height * w / sticker.width;
                    StickerService.update(sticker.modelData.id, {
                        width: w,
                        x: cx - w / 2,
                        y: cy - h / 2
                    });
                }
            }

            // Remove
            Rectangle {
                visible: root.editable && hover.hovered
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.margins: -12
                width: 26
                height: 26
                radius: 13
                color: Theme.error
                Icon {
                    anchors.centerIn: parent
                    text: "close"
                    size: 16
                    color: Theme.textOnPrimary
                }
                TapHandler {
                    onTapped: StickerService.remove(sticker.modelData.id)
                }
            }

            // Resize from the bottom-right corner
            Rectangle {
                visible: root.editable && hover.hovered
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                anchors.margins: -8
                width: 18
                height: 18
                radius: 9
                color: Theme.primary
                border.width: 2
                border.color: Theme.background
                DragHandler {
                    target: null
                    cursorShape: Qt.SizeFDiagCursor
                    property real startWidth: 0
                    onActiveChanged: {
                        if (active)
                            startWidth = sticker.width;
                        else
                            StickerService.update(sticker.modelData.id, {
                                width: sticker.width
                            });
                    }
                    onTranslationChanged: if (active)
                        sticker.width = Math.max(48, startWidth + translation.x)
                }
            }
        }
    }
}
