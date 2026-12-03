import QtQuick

// The greeter's colors and fonts: casquinha's palette (lyne format, from
// greeter.json) with the same fallbacks as casquinha's Theme.
QtObject {
    property var palette: ({})

    function pick(key: string, fallback: string): color {
        return palette[key] || fallback;
    }

    readonly property color background: pick("background", "#131318")
    readonly property color surface: pick("surface0", "#1f1f25")
    readonly property color text: pick("text", "#e5e1e9")
    readonly property color textMuted: pick("subtext", "#c7c5d0")
    readonly property color primary: pick("accent", "#c2c1ff")
    readonly property color textOnPrimary: pick("textReverse", "#2a2960")
    readonly property color outline: pick("surface3", "#46464f")
    readonly property color error: pick("error", "#ffb4ab")
    readonly property color warning: pick("warning", "#e0af68")

    // System-wide fonts only: the greeter user can't see ~/.local/share/fonts
    // (Google Sans Flex: system/fonts/install.sh)
    readonly property string font: "Google Sans Flex"
    readonly property string fontIcon: "Material Symbols Rounded"
}
