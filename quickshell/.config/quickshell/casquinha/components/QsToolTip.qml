// Ported from lyne-dots (https://github.com/caioax/lyne-dots, GPL-3.0), adapted for casquinha.
import QtQuick
import qs.services
import QtQuick.Controls

// Hover hint inside a shell window, drawn like the tray tooltip. Put it in
// the target: `QsToolTip { text: "Lock"; shown: mouse.containsMouse }`
ToolTip {
    id: root

    property bool shown: false

    visible: shown && text !== ""
    delay: Theme.animDurationLong
    padding: Theme.padding
    topPadding: Math.round(Theme.padding * 0.75)
    bottomPadding: topPadding
    // Above the target, kept inside the window by the popup margins
    y: -implicitHeight - Math.round(Theme.padding / 2)
    margins: Theme.spacing

    enter: Transition {
        NumberAnimation {
            property: "opacity"
            from: 0
            to: 1
            duration: Theme.animDurationShort
        }
    }
    exit: Transition {
        NumberAnimation {
            property: "opacity"
            from: 1
            to: 0
            duration: Theme.animDurationShort
        }
    }

    background: Rectangle {
        radius: Theme.radius
        color: Theme.backgroundTransparentColor
        border.width: 1
        border.color: Theme.surface2Color
    }

    contentItem: Text {
        text: root.text
        font.family: Theme.font
        font.pixelSize: Theme.fontSizeSmall
        font.bold: true
        color: Theme.textColor
    }
}
