// While counting down or recording, on each monitor that needs it: the
// stickers, a dashed red outline just outside the recorded region (so it
// stays out of the video) and the countdown. Click-through.

pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Shapes
import Quickshell
import Quickshell.Wayland
import qs.services
import qs.modules.screenshot

Variants {
    model: Quickshell.screens

    PanelWindow {
        id: win
        required property var modelData
        screen: modelData

        readonly property bool recorded: RecordService.monitor === modelData.name
        readonly property bool hasStickers: StickerService.onScreen(modelData.name).length > 0

        visible: RecordService.busy && (recorded || hasStickers)
        anchors {
            top: true
            bottom: true
            left: true
            right: true
        }
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "casquinha-record"
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
        color: "transparent"
        mask: Region {}

        StickerCanvas {
            anchors.fill: parent
            screenName: win.modelData.name
            editable: false
        }

        // Outline around a region (a whole screen has no room for one)
        Shape {
            id: frame
            anchors.fill: parent
            visible: win.recorded && !RecordService.wholeScreen
            readonly property real gap: 3
            readonly property rect r: RecordService.region

            ShapePath {
                strokeColor: RecordService.paused ? Theme.warningColor : Theme.error
                strokeWidth: 2
                strokeStyle: ShapePath.DashLine
                dashPattern: [4, 3]
                fillColor: "transparent"
                startX: frame.r.x - frame.gap
                startY: frame.r.y - frame.gap
                PathLine {
                    x: frame.r.x + frame.r.width + frame.gap
                    y: frame.r.y - frame.gap
                }
                PathLine {
                    x: frame.r.x + frame.r.width + frame.gap
                    y: frame.r.y + frame.r.height + frame.gap
                }
                PathLine {
                    x: frame.r.x - frame.gap
                    y: frame.r.y + frame.r.height + frame.gap
                }
                PathLine {
                    x: frame.r.x - frame.gap
                    y: frame.r.y - frame.gap
                }
            }
        }

        // 3, 2, 1 in the middle of what will be recorded
        Rectangle {
            visible: win.recorded && RecordService.countdown > 0
            x: RecordService.region.x + RecordService.region.width / 2 - width / 2
            y: RecordService.region.y + RecordService.region.height / 2 - height / 2
            width: 140
            height: 140
            radius: 70
            color: Qt.alpha(Theme.background, 0.85)
            border.width: 3
            border.color: Theme.error

            Text {
                id: number
                anchors.centerIn: parent
                text: RecordService.countdown
                color: Theme.text
                font.family: Theme.fontText
                font.pixelSize: 64
                font.weight: Font.Bold
                font.features: {
                    "tnum": 1
                }
                onTextChanged: pop.restart()
                NumberAnimation on scale {
                    id: pop
                    from: 1.3
                    to: 1
                    duration: 300
                    easing.type: Easing.OutBack
                }
            }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.top: parent.bottom
                anchors.topMargin: 12
                text: "Super+Shift+R cancels"
                color: Theme.text
                style: Text.Outline
                styleColor: Qt.alpha("black", 0.5)
                font.family: Theme.fontText
                font.pixelSize: Theme.fontSize - 2
            }
        }
    }
}
