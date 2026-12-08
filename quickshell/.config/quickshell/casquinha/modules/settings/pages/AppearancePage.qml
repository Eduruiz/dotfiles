// Settings › Appearance: wallpaper (picker, fit), colors (from the
// wallpaper or a preset) and which apps follow the theme.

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

    SettingsSection {
        title: "Wallpaper"
        note: WallpaperService.folder.replace(Quickshell.env("HOME"), "~")

        // Only with skwd-wall installed
        SettingsRow {
            visible: WallpaperService.skwdInstalled === true
            title: "Engine"
            description: WallpaperService.switching ? "Switching…" : WallpaperService.useSkwd ? "skwd-wall draws it, with its transitions" : "Casquinha draws it"
            SegmentedControl {
                width: 300
                enabled: !WallpaperService.switching
                options: [
                    {
                        label: "Casquinha"
                    },
                    {
                        label: "skwd-wall"
                    }
                ]
                currentIndex: WallpaperService.useSkwd ? 1 : 0
                onSelected: i => WallpaperService.setEngine(i === 1 ? "skwd" : "casquinha")
            }
        }

        WallpaperGrid {
            selected: ThemeService.wallpaper
            onPicked: path => WallpaperService.pick(path)
        }

        SettingsRow {
            visible: WallpaperService.useSkwd
            title: "skwd-wall"
            description: "Fit, transitions, online sources and schedules (Super+Shift+W)"
            ActionButton {
                icon: "wallpaper"
                text: "Open"
                baseColor: Theme.surfaceHigh
                onClicked: WallpaperService.openSkwd()
            }
        }

        SettingsRow {
            visible: !WallpaperService.useSkwd
            title: "Fit"
            description: "How the image fills the screen (desktop and login screen)"
            SegmentedControl {
                width: 360
                options: WallpaperService.fills.map(f => ({
                            label: f.label
                        }))
                currentIndex: Math.max(0, WallpaperService.fills.findIndex(f => f.key === WallpaperService.fill))
                onSelected: i => WallpaperService.setFill(WallpaperService.fills[i].key)
            }
        }
    }

    SettingsSection {
        title: "Colors"

        SettingsRow {
            title: "Source"
            description: ThemeService.mode !== "auto" ? "A ready-made theme; the wallpaper stays as it is" : ThemeService.fromSkwd ? "skwd-wall's theme: pick its engine and scheme in its theme bar" : "Material colors picked from the wallpaper"
            SegmentedControl {
                width: 300
                options: [
                    {
                        label: "From wallpaper"
                    },
                    {
                        label: "Preset"
                    }
                ]
                currentIndex: ThemeService.mode === "auto" ? 0 : 1
                onSelected: i => i === 0 ? ThemeService.useWallpaperColors() : ThemeService.usePreset(ThemeService.preset)
            }
        }

        // Presets: name and a strip of its colors
        GridLayout {
            Layout.fillWidth: true
            visible: ThemeService.mode === "preset"
            columns: 4
            columnSpacing: 10
            rowSpacing: 10

            Repeater {
                model: ThemeService.presets

                Rectangle {
                    id: preset
                    required property string modelData
                    readonly property bool current: ThemeService.mode === "preset" && ThemeService.preset === modelData
                    property var palette: ({})
                    property string label: modelData

                    Layout.fillWidth: true
                    implicitHeight: 64
                    radius: 14
                    color: palette.background ?? Theme.surfaceHigh
                    border.width: current ? 3 : 1
                    border.color: current ? Theme.primary : Qt.alpha(Theme.text, 0.12)

                    FileView {
                        path: ThemeService.themesDir + "/" + preset.modelData + ".json"
                        onLoaded: {
                            try {
                                const t = JSON.parse(text());
                                preset.palette = t.palette ?? {};
                                preset.label = t.name ?? preset.modelData;
                            } catch (e) {}
                        }
                    }

                    ColumnLayout {
                        anchors.fill: parent
                        anchors.margins: 10
                        spacing: 6
                        Text {
                            text: preset.label
                            color: preset.palette.text ?? Theme.text
                            font.family: Theme.fontText
                            font.pixelSize: Theme.fontSize - 2
                            font.weight: Font.DemiBold
                        }
                        Row {
                            spacing: 4
                            Repeater {
                                model: ["accent", "success", "warning", "error", "surface2"]
                                Rectangle {
                                    required property string modelData
                                    width: 16
                                    height: 16
                                    radius: 8
                                    color: preset.palette[modelData] ?? "transparent"
                                }
                            }
                        }
                    }

                    HoverHandler {
                        cursorShape: Qt.PointingHandCursor
                    }
                    TapHandler {
                        onTapped: ThemeService.usePreset(preset.modelData)
                    }
                    activeFocusOnTab: true
                    Keys.onReturnPressed: ThemeService.usePreset(preset.modelData)
                    Keys.onSpacePressed: ThemeService.usePreset(preset.modelData)
                    FocusRing {}
                }
            }
        }
    }

    SettingsSection {
        title: "Apply the theme to"
        note: "Apps read their colors when they start: reopen them to see a change"

        Repeater {
            model: [
                {
                    key: "theme.applyKitty",
                    title: "kitty",
                    description: "Terminal colors (current-theme.conf)"
                },
                {
                    key: "theme.applyNeovim",
                    title: "Neovim",
                    description: "Palette file read by the Neovim colorscheme"
                },
                {
                    key: "theme.applyGtk",
                    title: "GTK apps",
                    description: "Nemo, file dialogs, GNOME apps"
                },
                {
                    key: "theme.applyQt",
                    title: "Qt apps",
                    description: "qt6ct color scheme (OBS, qBittorrent…)"
                },
                {
                    key: "theme.applyHyprtoolkit",
                    title: "Hyprland dialogs",
                    description: "Password prompts (polkit) and other hypr* windows"
                },
                {
                    key: "theme.applyZathura",
                    title: "Zathura",
                    description: "PDF viewer; the page itself follows with Ctrl+R"
                },
                {
                    key: "theme.applyYazi",
                    title: "yazi",
                    description: "Terminal file manager: tabs, borders, the hovered row"
                },
                {
                    key: "theme.applyLuciole",
                    title: "Luciole",
                    description: "File manager and its file dialogs"
                },
                {
                    key: "theme.applyIcons",
                    title: "Folder icons",
                    description: "Tela's folders and drives in the accent"
                }
            ]

            SettingsRow {
                required property var modelData
                title: modelData.title
                description: modelData.description
                QsSwitch {
                    checked: Settings.get(parent.parent.modelData.key, true)
                    onToggled: {
                        Settings.set(parent.parent.modelData.key, checked);
                        ThemeService.reapply();
                    }
                }
            }
        }
    }
}
