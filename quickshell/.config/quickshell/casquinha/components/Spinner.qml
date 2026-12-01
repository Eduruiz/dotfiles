// Ported from lyne-dots (https://github.com/caioax/lyne-dots, GPL-3.0), adapted for casquinha.
pragma ComponentBehavior: Bound
import QtQuick
import qs.services

Text {
    id: root

    property bool running: true
    property int size: Theme.fontSizeIcon

    color: Theme.textColor

    text: "progress_activity"
    font.family: Theme.fontIcon
    font.pixelSize: size

    visible: running

    RotationAnimator on rotation {
        from: 0
        to: 360
        duration: 800
        loops: Animation.Infinite
        running: root.running
    }
}
