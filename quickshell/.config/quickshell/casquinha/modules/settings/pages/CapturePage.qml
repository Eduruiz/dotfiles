// Settings › Capture: screenshots (Super+Shift+S) and screen
// recording (gpu-screen-recorder).

pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs.services
import qs.components

ColumnLayout {
    id: root

    spacing: 24

    function home(path: string): string {
        return path.replace(Quickshell.env("HOME"), "~");
    }
    function expand(path: string): string {
        return path.replace(/^~(?=\/|$)/, Quickshell.env("HOME"));
    }
    function toggleIn(key: string, list: var, item: string): void {
        Settings.set(key, list.includes(item) ? list.filter(x => x !== item) : list.concat([item]));
    }

    readonly property var modes: [
        {
            key: "region",
            label: "Region"
        },
        {
            key: "window",
            label: "Window"
        },
        {
            key: "screen",
            label: "Screen"
        }
    ]
    readonly property var actions: [
        {
            key: "save",
            label: "Save"
        },
        {
            key: "copy",
            label: "Copy"
        },
        {
            key: "edit",
            label: "Edit"
        }
    ]
    readonly property var formats: ["hex", "rgb", "hsl"]
    readonly property var qualities: [
        {
            key: "medium",
            label: "Medium"
        },
        {
            key: "high",
            label: "High"
        },
        {
            key: "very_high",
            label: "Very high"
        },
        {
            key: "ultra",
            label: "Ultra"
        }
    ]

    // OCR languages installed for tesseract (minus "osd", which is no language)
    property var ocrInstalled: []
    Process {
        running: true
        command: ["sh", "-c", "tesseract --list-langs 2>/dev/null | tail -n +2"]
        stdout: StdioCollector {
            onStreamFinished: root.ocrInstalled = text.split("\n").filter(l => l !== "" && l !== "osd")
        }
    }

    SettingsSection {
        title: "Screenshots"

        SettingsRow {
            title: "Opens in"
            description: "Mode when the screenshot tool opens (switch with Tab there)"
            SegmentedControl {
                width: 320
                options: root.modes.map(m => ({
                            label: m.label
                        }))
                currentIndex: Math.max(0, root.modes.findIndex(m => m.key === Theme.screenshotMode))
                onSelected: i => Settings.set("screenshot.mode", root.modes[i].key)
            }
        }
        SettingsRow {
            title: "Enter does"
            description: "Save to the folder (and copy), only copy, or open the editor"
            SegmentedControl {
                width: 320
                options: root.actions.map(a => ({
                            label: a.label
                        }))
                currentIndex: Math.max(0, root.actions.findIndex(a => a.key === Theme.screenshotAction))
                onSelected: i => Settings.set("screenshot.action", root.actions[i].key)
            }
        }
        SettingsRow {
            title: "Folder"
            SettingsTextField {
                width: 320
                text: root.home(Theme.screenshotFolder)
                placeholder: "~/Pictures"
                onCommitted: t => Settings.set("screenshot.folder", root.expand(t.trim()))
            }
        }
        SettingsRow {
            title: "File name"
            description: "strftime format: %Y year, %m month, %d day, %H-%M-%S time"
            SettingsTextField {
                width: 320
                text: Theme.screenshotFilename
                placeholder: "Screenshot_%Y-%m-%d_%H-%M-%S"
                onCommitted: t => Settings.set("screenshot.filename", t.trim() || "Screenshot_%Y-%m-%d_%H-%M-%S")
            }
        }
        SettingsRow {
            title: "Dim outside the selection"
            SettingsSlider {
                width: 300
                from: 0
                to: 90
                stepSize: 5
                value: Math.round(Theme.screenshotDim * 100)
                format: v => `${v}%`
                onMoved: v => Settings.set("screenshot.dim", v)
            }
        }
        SettingsRow {
            title: "Color picker format"
            SegmentedControl {
                width: 240
                options: root.formats.map(f => ({
                            label: f.toUpperCase()
                        }))
                currentIndex: Math.max(0, root.formats.indexOf(Theme.screenshotColorFormat))
                onSelected: i => Settings.set("screenshot.colorFormat", root.formats[i])
            }
        }
        SettingsRow {
            title: "Text recognition (OCR) languages"
            description: root.ocrInstalled.length ? "Languages tesseract reads in a selection (more: tesseract-data-* packages)" : "Install tesseract and a tesseract-data-* package to copy text from screenshots"
            stacked: true
            ChipToggles {
                width: parent.width
                options: root.ocrInstalled.map(l => ({
                            key: l,
                            label: l
                        }))
                selected: Theme.screenshotOcrLanguages
                onToggledKey: k => root.toggleIn("screenshot.ocrLanguages", Theme.screenshotOcrLanguages, k)
            }
        }
        SettingsRow {
            title: "Guides"
            description: "Lines across the screen at the pointer"
            QsSwitch {
                checked: Theme.screenshotGuides
                onToggled: Settings.set("screenshot.guides", checked)
            }
        }
        SettingsRow {
            title: "Key hints"
            QsSwitch {
                checked: Theme.screenshotHints
                onToggled: Settings.set("screenshot.hints", checked)
            }
        }
        SettingsRow {
            title: "Animations"
            QsSwitch {
                checked: Theme.screenshotAnimations
                onToggled: Settings.set("screenshot.animations", checked)
            }
        }
    }

    SettingsSection {
        title: "Screen recording"
        note: "Takes effect on the next recording"

        SettingsRow {
            title: "Folder"
            SettingsTextField {
                width: 320
                text: Settings.get("record.folder", "") === "" ? "" : root.home(RecordService.folder)
                placeholder: "~/Videos/Recordings"
                onCommitted: t => Settings.set("record.folder", root.expand(t.trim()))
            }
        }
        SettingsRow {
            title: "Frame rate"
            SegmentedControl {
                width: 200
                options: [
                    {
                        label: "30 fps"
                    },
                    {
                        label: "60 fps"
                    }
                ]
                currentIndex: RecordService.fps === 30 ? 0 : 1
                onSelected: i => Settings.set("record.fps", i === 0 ? 30 : 60)
            }
        }
        SettingsRow {
            title: "Quality"
            description: "Higher means bigger files"
            SegmentedControl {
                width: 400
                options: root.qualities.map(q => ({
                            label: q.label
                        }))
                currentIndex: Math.max(0, root.qualities.findIndex(q => q.key === RecordService.quality))
                onSelected: i => Settings.set("record.quality", root.qualities[i].key)
            }
        }
    }
}
