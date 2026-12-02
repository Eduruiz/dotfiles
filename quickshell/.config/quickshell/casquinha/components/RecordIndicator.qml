// Bar indicator while recording (on every monitor): pulsing red dot and the
// time, pause/resume and stop buttons. During the countdown it shows the
// seconds left; a click cancels.

import QtQuick
import qs.services

Item {
    id: root
    implicitWidth: row.implicitWidth
    implicitHeight: row.implicitHeight

    readonly property bool counting: RecordService.countdown > 0

    Row {
        id: row
        spacing: 8

        Rectangle {
            id: dot
            anchors.verticalCenter: parent.verticalCenter
            width: 10
            height: 10
            radius: 5
            color: RecordService.paused ? Theme.warningColor : Theme.error
            opacity: 1

            SequentialAnimation on opacity {
                running: RecordService.recording && !RecordService.paused
                loops: Animation.Infinite
                onStopped: dot.opacity = 1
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
            text: root.counting ? `Recording in ${RecordService.countdown}…` : RecordService.paused ? `Paused ${RecordService.formatElapsed()}` : RecordService.formatElapsed()
            color: Theme.text
            font.family: Theme.fontText
            font.pixelSize: Theme.fontSize - 1
            font.features: {
                "tnum": 1
            }
        }

        Icon {
            anchors.verticalCenter: parent.verticalCenter
            visible: RecordService.recording && RecordService.mic
            text: "mic"
            size: Theme.iconSize - 4
            color: Theme.textMuted
        }

        // Pause / resume
        Icon {
            anchors.verticalCenter: parent.verticalCenter
            visible: RecordService.recording
            text: RecordService.paused ? "play_circle" : "pause_circle"
            filled: true
            size: Theme.iconSize
            color: pauseHover.hovered ? Theme.text : Theme.textMuted
            HoverHandler {
                id: pauseHover
                cursorShape: Qt.PointingHandCursor
            }
            TapHandler {
                onTapped: RecordService.pause()
            }
        }

        // Stop (or cancel the countdown)
        Icon {
            anchors.verticalCenter: parent.verticalCenter
            text: root.counting ? "cancel" : "stop_circle"
            filled: true
            size: Theme.iconSize
            color: Theme.error
            scale: stopHover.hovered ? 1.12 : 1
            Behavior on scale {
                NumberAnimation {
                    duration: 100
                }
            }
            HoverHandler {
                id: stopHover
                cursorShape: Qt.PointingHandCursor
            }
            TapHandler {
                onTapped: RecordService.stop()
            }
        }
    }
}
