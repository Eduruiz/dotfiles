// Numeric setting: a track with a handle and the value as text.
// Keyboard: ←/→ (h/l) step, Shift ×5. `format` turns the value into text.
//
//   SettingsSlider { from: 1; to: 10; value: …; onMoved: v => Settings.set(…, v) }

import QtQuick
import QtQuick.Layouts
import qs.services

RowLayout {
    id: root

    property real from: 0
    property real to: 100
    property real stepSize: 1
    property real value: 0
    property var format: v => String(v)
    signal moved(real value)

    readonly property real pos: Math.max(0, Math.min(1, (value - from) / (to - from)))

    function setTo(v: real): void {
        const stepped = Math.round((v - from) / stepSize) * stepSize + from;
        const clamped = Math.max(from, Math.min(to, Number(stepped.toFixed(4))));
        if (clamped !== value)
            moved(clamped);
    }

    implicitWidth: 300
    spacing: 14

    Item {
        id: track
        Layout.fillWidth: true
        implicitHeight: 28

        activeFocusOnTab: true
        Keys.onPressed: event => {
            const k = event.key;
            const d = (k === Qt.Key_Left || k === Qt.Key_H) ? -1 : (k === Qt.Key_Right || k === Qt.Key_L) ? 1 : 0;
            if (d === 0)
                return;
            root.setTo(root.value + d * root.stepSize * (event.modifiers & Qt.ShiftModifier ? 5 : 1));
            event.accepted = true;
        }

        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width
            height: 6
            radius: 3
            color: Theme.surfaceHigh
            Rectangle {
                width: handle.x + handle.width / 2
                height: parent.height
                radius: 3
                color: Theme.primary
            }
        }

        Rectangle {
            id: handle
            anchors.verticalCenter: parent.verticalCenter
            x: root.pos * (track.width - width)
            width: 20
            height: 20
            radius: 10
            color: Theme.primary
            border.width: track.activeFocus ? 3 : 0
            border.color: Theme.text
            Behavior on x {
                enabled: !drag.pressed
                NumberAnimation {
                    duration: 100
                }
            }
        }

        MouseArea {
            id: drag
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            function pick(mx) {
                track.forceActiveFocus();
                root.setTo(root.from + Math.max(0, Math.min(1, (mx - handle.width / 2) / (track.width - handle.width))) * (root.to - root.from));
            }
            onPressed: mouse => pick(mouse.x)
            onPositionChanged: mouse => pick(mouse.x)
        }
    }

    Text {
        Layout.preferredWidth: 64
        horizontalAlignment: Text.AlignRight
        text: root.format(root.value)
        color: Theme.text
        font.family: Theme.fontText
        font.pixelSize: Theme.fontSize - 2
        font.features: {
            "tnum": 1
        }
    }
}
