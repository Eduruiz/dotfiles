// Settings › Login screen: casquinha-greeter (greetd). GreeterSync copies
// the palette, wallpaper and these choices to /var/lib/casquinha-greeter.

pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs.services
import qs.components
import qs.modules.settings

ColumnLayout {
    id: root

    spacing: 24

    // The shared directory exists only after system/greetd/install.sh
    property bool installed: true
    Process {
        running: true
        command: ["test", "-w", GreeterSync.dir]
        onExited: code => root.installed = code === 0
    }

    Rectangle {
        Layout.fillWidth: true
        visible: !root.installed
        implicitHeight: warn.implicitHeight + 24
        radius: 14
        color: Qt.alpha(Theme.warningColor, 0.12)
        border.color: Qt.alpha(Theme.warningColor, 0.4)
        Text {
            id: warn
            anchors.fill: parent
            anchors.margins: 12
            wrapMode: Text.Wrap
            text: `The login screen isn't installed (${GreeterSync.dir} is missing): run system/greetd/install.sh with sudo.`
            color: Theme.text
            font.family: Theme.fontText
            font.pixelSize: Theme.fontSize - 2
        }
    }

    SettingsSection {
        title: "Login screen"

        SettingsRow {
            title: "Keep in sync"
            description: "Copy the theme, wallpaper and weather to the login screen"
            QsSwitch {
                checked: GreeterSync.enabled
                onToggled: Settings.set("greeter.sync", checked)
            }
        }

        SettingsRow {
            title: "Password on"
            description: "Monitor with the clock and the password field; the others show only the wallpaper"
            SegmentedControl {
                readonly property var names: Quickshell.screens.map(s => s.name)
                width: Math.max(220, names.length * 130)
                options: names.map(n => ({
                            label: n
                        }))
                currentIndex: Math.max(0, names.indexOf(GreeterSync.monitor))
                onSelected: i => Settings.set("greeter.monitor", names[i])
            }
        }
    }

    SettingsSection {
        title: "Wallpaper"

        SettingsRow {
            title: "Same as the desktop"
            description: "Off: pick a different image for the login screen"
            QsSwitch {
                checked: Settings.get("greeter.wallpaper", "") === ""
                onToggled: Settings.set("greeter.wallpaper", checked ? "" : ThemeService.wallpaper)
            }
        }

        WallpaperGrid {
            visible: Settings.get("greeter.wallpaper", "") !== ""
            selected: Settings.get("greeter.wallpaper", "")
            onPicked: path => Settings.set("greeter.wallpaper", path)
        }
    }
}
