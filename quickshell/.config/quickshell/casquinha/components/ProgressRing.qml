// Ported from lyne-dots (https://github.com/caioax/lyne-dots, GPL-3.0), adapted for casquinha.
pragma ComponentBehavior: Bound
import QtQuick
import qs.services
import QtQuick.Shapes

// Circular (or partial arc) progress indicator.
// value is 0-100. Angles in degrees, 0 = 3 o'clock, clockwise.
Item {
    id: root

    property real value: 0
    property real startAngle: -90
    property real sweepAngle: 360
    property real strokeWidth: 6
    property color color: Theme.accentColor
    property color trackColor: Theme.surface2Color
    // false: draw `value` as is (for values that already change continuously,
    // like a countdown; restarting an eased animation 20×/s looks jittery).
    property bool animated: true

    // casquinha: explicit animation (a Behavior on a custom property crashes
    // the Quickshell/Qt build from the repos).
    // Plain value, not a binding: animations don't break bindings, so a binding
    // here would snap to each new value and fight the animation (back-and-forth).
    property real animatedValue: 0
    Component.onCompleted: animatedValue = Math.max(0, Math.min(100, value))
    onValueChanged: {
        const v = Math.max(0, Math.min(100, value));
        if (!animated) {
            valueAnim.stop();
            animatedValue = v;
            return;
        }
        valueAnim.to = v;
        valueAnim.restart();
    }
    NumberAnimation {
        id: valueAnim
        target: root
        property: "animatedValue"
        duration: Theme.animDurationLong
        easing.type: Easing.OutCubic
    }

    readonly property real _radius: (Math.min(width, height) - strokeWidth) / 2

    Shape {
        anchors.fill: parent
        // casquinha: GeometryRenderer (default) + MSAA. The CurveRenderer
        // re-triangulates the arc on every change and jitters while animating.
        preferredRendererType: Shape.GeometryRenderer
        layer.enabled: true
        layer.samples: 4

        ShapePath {
            fillColor: "transparent"
            strokeColor: root.trackColor
            strokeWidth: root.strokeWidth
            capStyle: ShapePath.RoundCap

            PathAngleArc {
                centerX: root.width / 2
                centerY: root.height / 2
                radiusX: root._radius
                radiusY: root._radius
                startAngle: root.startAngle
                sweepAngle: root.sweepAngle
            }
        }

        ShapePath {
            fillColor: "transparent"
            // Rests on the color at alpha 0: animating from "transparent" flashes dark
            strokeColor: root.animatedValue > 0 ? root.color : Qt.alpha(root.color, 0)
            strokeWidth: root.strokeWidth
            capStyle: ShapePath.RoundCap

            PathAngleArc {
                centerX: root.width / 2
                centerY: root.height / 2
                radiusX: root._radius
                radiusY: root._radius
                startAngle: root.startAngle
                sweepAngle: root.sweepAngle * root.animatedValue / 100
            }
        }
    }
}
