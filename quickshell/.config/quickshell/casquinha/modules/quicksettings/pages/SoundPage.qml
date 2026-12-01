// Ported from lyne-dots (https://github.com/caioax/lyne-dots, GPL-3.0), adapted for casquinha.
pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import qs.services
import qs.components

// Default output (sink) and input (source) device selection
Item {
    id: root

    signal backRequested

    Layout.fillWidth: true
    implicitHeight: main.implicitHeight

    ColumnLayout {
        id: main
        anchors.left: parent.left
        anchors.right: parent.right
        spacing: Theme.spacing

        PageHeader {
            Layout.bottomMargin: Theme.padding
            icon: AudioService.systemIcon
            title: "Sound"
            subtitle: AudioService.deviceName(AudioService.sink)
            onBackClicked: root.backRequested()
        }

        DeviceSection {
            icon: "speaker"
            title: "Output"
            devices: AudioService.sinks
            current: AudioService.sink
            isSink: true
        }

        DeviceSection {
            icon: "mic"
            title: "Input"
            devices: AudioService.sources
            current: AudioService.source
            isSink: false
        }
    }

    component DeviceSection: Card {
        id: section

        required property string icon
        required property string title
        required property var devices
        required property var current
        required property bool isSink

        Layout.fillWidth: true

        CardHeader {
            icon: section.icon
            title: section.title
            subtitle: section.devices.length + (section.devices.length === 1 ? " device" : " devices")
        }

        Text {
            visible: section.devices.length === 0
            text: "No devices"
            font.family: Theme.font
            font.pixelSize: Theme.fontSizeSmall
            color: Theme.subtextColor
        }

        Repeater {
            model: section.devices

            DeviceRow {
                required property var modelData
                readonly property bool isCurrent: section.current !== null && modelData.id === section.current.id

                Layout.leftMargin: Theme.padding
                Layout.rightMargin: Theme.padding
                title: AudioService.deviceName(modelData)
                subtitle: isCurrent ? "In use" : ""
                icon: AudioService.deviceIcon(modelData, section.isSink)
                active: isCurrent
                onClicked: {
                    if (section.isSink)
                        AudioService.setDefaultSink(modelData);
                    else
                        AudioService.setDefaultSource(modelData);
                }
            }
        }
    }
}
