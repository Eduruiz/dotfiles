// Bar indicator while recording: pulsing red dot + elapsed time. Click stops.

import QtQuick
import qs.services

Item {
    id: root
    implicitWidth: row.implicitWidth
    implicitHeight: row.implicitHeight

    Row {
        id: row
        spacing: 8

        Rectangle {
            id: dot
            anchors.verticalCenter: parent.verticalCenter
            width: 10
            height: 10
            radius: 5
            color: Theme.error

            SequentialAnimation on opacity {
                running: RecordService.recording
                loops: Animation.Infinite
                NumberAnimation {
                    to: 0.3
                    duration: 700
                    easing.type: Easing.InOutQuad
                }
                NumberAnimation {
                    to: 1
                    duration: 700
                    easing.type: Easing.InOutQuad
                }
            }
        }

        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: RecordService.formatElapsed()
            color: Theme.text
            font.family: Theme.fontText
            font.pixelSize: Theme.fontSize - 1
            font.features: {
                "tnum": 1
            }
        }

        Icon {
            anchors.verticalCenter: parent.verticalCenter
            visible: RecordService.withAudio
            text: "mic"
            size: Theme.iconSize - 4
            color: Theme.textMuted
        }

        Icon {
            anchors.verticalCenter: parent.verticalCenter
            text: "stop_circle"
            filled: true
            size: Theme.iconSize
            color: Theme.error
        }
    }

    MouseArea {
        anchors.fill: parent
        anchors.margins: -6
        cursorShape: Qt.PointingHandCursor
        onClicked: RecordService.stop()
    }
}
