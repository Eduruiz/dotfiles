// "Wavy" progress bar (Material 3 expressive style, as in ii/lyne):
// the played part becomes an animated wave while playing; the rest is a straight line.
// Click/drag seeks (signal moved(v), v in 0–1).

import QtQuick
import qs.services

Item {
    id: root
    property real value: 0
    property bool playing: false
    property bool seekable: true
    property color color: Theme.primary
    property color trackColor: Theme.outline
    property real amplitude: 3
    property real wavelength: 22
    signal moved(real v)

    implicitHeight: 20
    implicitWidth: 200

    readonly property real shown: mouse.pressed ? mouse.dragValue : Math.max(0, Math.min(1, value))
    property real phase: 0
    // Amplitude animates between 0 (paused = straight line) and full (playing).
    // Plain value, not a binding: animations don't break bindings, so a binding
    // here would snap to each new value and fight the animation (back-and-forth).
    property real amp: 0
    Component.onCompleted: amp = playing ? amplitude : 0
    // (no Behavior on custom properties: it crashes this Quickshell/Qt build)
    onPlayingChanged: {
        ampAnim.to = playing ? amplitude : 0;
        ampAnim.restart();
    }
    NumberAnimation {
        id: ampAnim
        target: root
        property: "amp"
        duration: 300
        easing.type: Easing.OutCubic
    }

    NumberAnimation on phase {
        running: root.playing && root.visible
        from: 0
        to: Math.PI * 2
        duration: 1400
        loops: Animation.Infinite
    }

    onShownChanged: canvas.requestPaint()
    onPhaseChanged: canvas.requestPaint()
    onAmpChanged: canvas.requestPaint()
    onColorChanged: canvas.requestPaint()
    onTrackColorChanged: canvas.requestPaint()

    Canvas {
        id: canvas
        anchors.fill: parent
        onWidthChanged: requestPaint()
        onPaint: {
            const ctx = getContext("2d");
            ctx.reset();
            const mid = height / 2;
            const knobX = root.shown * width;
            const gap = 6;
            ctx.lineWidth = 3.5;
            ctx.lineCap = "round";

            // Remaining (straight)
            if (knobX + gap < width) {
                ctx.strokeStyle = root.trackColor;
                ctx.beginPath();
                ctx.moveTo(knobX + gap, mid);
                ctx.lineTo(width, mid);
                ctx.stroke();
            }
            // Played (wave)
            if (knobX - gap > 0) {
                ctx.strokeStyle = root.color;
                ctx.beginPath();
                const k = 2 * Math.PI / root.wavelength;
                for (let x = 0; x <= knobX - gap; x += 1) {
                    const y = mid + Math.sin(x * k - root.phase) * root.amp;
                    if (x === 0)
                        ctx.moveTo(x, y);
                    else
                        ctx.lineTo(x, y);
                }
                ctx.stroke();
            }
            // Marker (vertical pill)
            ctx.fillStyle = root.color;
            const kw = 4, kh = mouse.pressed || mouse.containsMouse ? 18 : 14;
            ctx.beginPath();
            ctx.roundedRect(knobX - kw / 2, mid - kh / 2, kw, kh, 2, 2);
            ctx.fill();
        }
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        anchors.margins: -4
        enabled: root.seekable
        hoverEnabled: true
        cursorShape: root.seekable ? Qt.PointingHandCursor : Qt.ArrowCursor
        property real dragValue: 0
        function valueAt(x) {
            return Math.max(0, Math.min(1, (x - 4) / root.width));
        }
        onPressed: m => {
            dragValue = valueAt(m.x);
            canvas.requestPaint();
        }
        onPositionChanged: m => {
            if (pressed)
                dragValue = valueAt(m.x);
            canvas.requestPaint();
        }
        onReleased: root.moved(dragValue)
        onContainsMouseChanged: canvas.requestPaint()
    }
}
