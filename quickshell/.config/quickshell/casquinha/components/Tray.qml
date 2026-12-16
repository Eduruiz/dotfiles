// System tray (StatusNotifierItem): Dropbox, Discord, etc.
// Left click: activate. Right click: app menu.
// Icons: Papirus' panel icon for the app, in the theme's colors
// (ThemeService.writeTrayIcons), when there is one; else the app's own.

import QtQuick
import Quickshell
import Quickshell.Services.SystemTray
import Quickshell.Io
import Quickshell.Widgets
import qs.services

Row {
    id: root
    spacing: 8
    readonly property bool hasItems: trayRepeater.count > 0

    // Bar window (needed to anchor the menu).
    property var barWindow

    // Names of the recolored Papirus panel icons
    property var papirus: ({})
    FileView {
        path: ThemeService.trayIconsDir + "/index.txt"
        watchChanges: true
        onFileChanged: reload()
        onLoaded: {
            const names = {};
            for (const n of text().split("\n"))
                if (n)
                    names[n] = true;
            root.papirus = names;
        }
    }

    // Unread count for the badge. Telegram: "Telegram Desktop (12)" in the
    // tooltip (its own icon draws the number)
    function unreadOf(it): int {
        if (it.id !== "TelegramDesktop")
            return 0;
        const m = /\((\d+)\)/.exec(it.tooltipTitle);
        return m ? Number(m[1]) : 0;
    }

    // Apps that send a picture rather than an icon name, by their item id
    function papirusFor(it, themeName: string): string {
        if (it.id === "TelegramDesktop")
            return "telegram-panel";
        // Sunshine: state from the tooltip (a pairing request keeps the
        // plain "Sunshine" one, so its lock can't be told apart)
        if (it.id === "Sunshine")
            return it.tooltipTitle.startsWith("Streaming started") ? "sunshine-playing-panel" : it.tooltipTitle.startsWith("Streaming paused") ? "sunshine-pausing-panel" : "sunshine-panel";
        // Fcitx on a plain keyboard layout (other input methods keep theirs)
        if (it.id === "Fcitx" && themeName.startsWith("input-keyboard"))
            return "fcitx-kbd-panel";
        for (const n of [themeName, themeName.replace(/-symbolic$/, ""), themeName + "-panel"])
            if (n && root.papirus[n])
                return n;
        return "";
    }

    Repeater {
        id: trayRepeater
        model: SystemTray.items

        IconImage {
            id: item
            required property SystemTrayItem modelData
            anchors.verticalCenter: parent.verticalCenter
            implicitSize: Theme.iconSize

            // A named icon (image://icon/<name>) missing from the icon theme
            // renders as a magenta checkerboard: use a Material Symbol instead.
            readonly property string themeIconName: modelData.icon.startsWith("image://icon/") ? modelData.icon.slice(13).split("?")[0] : ""
            readonly property string papirusName: root.papirusFor(modelData, themeIconName)
            readonly property int unread: root.unreadOf(modelData)
            readonly property bool missing: papirusName === "" && themeIconName !== "" && Quickshell.iconPath(themeIconName, true) === ""
            source: papirusName !== "" && root.papirus[papirusName] ? `file://${ThemeService.trayIconsDir}/${papirusName}.svg?${ThemeService.trayIconsRev}` : missing ? "" : modelData.icon

            Icon {
                anchors.centerIn: parent
                visible: item.missing
                text: item.themeIconName.includes("keyboard") ? "keyboard" : "apps"
                size: Theme.iconSize
            }

            // Count badge, like the updates button's
            Rectangle {
                visible: item.unread > 0 && item.papirusName !== ""
                anchors.horizontalCenter: parent.right
                anchors.verticalCenter: parent.top
                anchors.horizontalCenterOffset: -3
                anchors.verticalCenterOffset: 4
                height: 14
                width: Math.max(height, badgeText.implicitWidth + 6)
                radius: height / 2
                color: Theme.primary

                Text {
                    id: badgeText
                    anchors.centerIn: parent
                    text: item.unread > 99 ? "99+" : item.unread
                    color: Theme.background
                    font.family: Theme.fontText
                    font.pixelSize: 9
                    font.weight: Font.Bold
                }
            }

            QsMenuAnchor {
                id: menu
                menu: item.modelData.menu
                anchor.window: root.barWindow
                anchor.item: item
                anchor.edges: Edges.Bottom
                anchor.gravity: Edges.Bottom
            }

            MouseArea {
                anchors.fill: parent
                acceptedButtons: Qt.LeftButton | Qt.RightButton
                cursorShape: Qt.PointingHandCursor
                onClicked: mouse => {
                    const it = item.modelData;
                    if (mouse.button === Qt.LeftButton && !it.onlyMenu)
                        it.activate();
                    else if (it.hasMenu)
                        menu.open();
                }
            }
        }
    }
}
