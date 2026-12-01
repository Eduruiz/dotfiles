// Material Symbols icon (ligature: text = icon name, e.g. "wifi").

import QtQuick
import qs.services

Text {
    property real size: Theme.iconSize
    property bool filled: false

    font.family: Theme.fontIcon
    font.pixelSize: size
    // Material Symbols opsz ranges 20–48 (integer).
    font.variableAxes: ({
            "FILL": filled ? 1 : 0,
            "opsz": Math.round(Math.max(20, Math.min(48, size)))
        })
    // Native renderer (FreeType): Qt's default (distance field) renders
    // the overlapping contours of the filled variant (FILL=1) incorrectly.
    renderType: Text.NativeRendering
    color: Theme.text
    verticalAlignment: Text.AlignVCenter
    horizontalAlignment: Text.AlignHCenter
}
