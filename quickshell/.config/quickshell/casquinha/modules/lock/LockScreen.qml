pragma ComponentBehavior: Bound

// Lock screen: the login screen's look (casquinha-greeter) in the session.
// Every monitor gets the wallpaper; the one picked for the login screen
// (LockService.primaryMonitor) also gets the clock, weather, password
// field and power buttons; the cursor is moved there so it has the keyboard.
//
// The wallpaper is the desktop's, so unlocking only fades the clock and the
// field away and the desktop is there under it (a video picks up the same
// moment, WallpaperView).

import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Wayland
import qs.services
import qs.components

Scope {
    id: root

    // Keeps each screen's wallpaper decoded in Qt's image cache, so the lock
    // screen has it the moment it opens (no black frame while it loads)
    Variants {
        model: Quickshell.screens
        Image {
            required property var modelData
            visible: false
            source: ThemeService.wallpaper ? "file://" + WallpaperService.still(ThemeService.wallpaper) : ""
            asynchronous: true
            cache: true
            // Same fill as WallpaperView: part of the cache key
            fillMode: WallpaperService.fillMode(WallpaperService.fill)
            sourceSize: WallpaperService.fill === "center" ? undefined : Qt.size(modelData.width, modelData.height)
        }
    }

    WlSessionLock {
        locked: LockService.locked

        WlSessionLockSurface {
            id: surface

            readonly property bool primary: screen?.name === LockService.primaryMonitor
            color: "black"

            // Wallpaper: the desktop's, a video plays here while the
            // desktop's pauses under the lock (same clock: no jump)
            WallpaperView {
                anchors.fill: parent
                path: ThemeService.wallpaper
                cached: true
            }

            Loader {
                anchors.fill: parent
                active: surface.primary
                sourceComponent: content
            }
        }
    }

    Component {
        id: content

        Item {
            id: stage

            // Fades in when it locks, out once the password is accepted
            property bool shown: false
            Component.onCompleted: shown = true
            opacity: shown && LockService.status !== "done" ? 1 : 0
            Behavior on opacity {
                NumberAnimation {
                    duration: 300
                    easing.type: Easing.OutCubic
                }
            }

            // Clicks on the background disarm the power buttons and give the
            // keyboard back to the password field
            MouseArea {
                anchors.fill: parent
                onClicked: {
                    powerRow.armed = "";
                    input.forceActiveFocus();
                }
            }

            // ------------------------------------------------ clock + weather

            Column {
                id: info
                anchors.left: parent.left
                anchors.top: parent.top
                anchors.margins: 56
                spacing: 2

                Text {
                    text: Qt.formatTime(clock.date, "HH:mm")
                    color: Theme.text
                    font.family: Theme.fontText
                    font.pixelSize: 88
                    font.weight: Font.DemiBold
                }
                Text {
                    text: Qt.formatDate(clock.date, "dddd, MMMM d")
                    color: Theme.text
                    font.family: Theme.fontText
                    font.pixelSize: 22
                    font.weight: Font.Medium
                }
                Row {
                    visible: WeatherService.available
                    spacing: 8
                    topPadding: 10

                    Icon {
                        anchors.verticalCenter: parent.verticalCenter
                        text: WeatherService.available ? WeatherService.icon(WeatherService.current.code, WeatherService.current.isDay) : ""
                        size: 24
                        color: Theme.text
                    }
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: WeatherService.available ? `${WeatherService.current.temp}°  ${WeatherService.location}` : ""
                        color: Theme.text
                        font.family: Theme.fontText
                        font.pixelSize: 18
                    }
                }

                // Keeps light text readable on bright wallpapers
                layer.enabled: true
                layer.effect: MultiEffect {
                    shadowEnabled: true
                    shadowColor: Qt.alpha("black", 0.6)
                    shadowBlur: 0.8
                    shadowVerticalOffset: 2
                }
            }

            SystemClock {
                id: clock
                precision: SystemClock.Minutes
            }

            // ------------------------------------------------ password

            Rectangle {
                id: field
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.bottom: parent.bottom
                anchors.bottomMargin: 120
                width: 380
                height: 52
                radius: height / 2
                color: Qt.alpha(Theme.surface, 0.88)
                border.width: 2
                border.color: LockService.status === "failed" ? Theme.error : input.activeFocus ? Qt.alpha(Theme.primary, 0.6) : "transparent"
                Behavior on border.color {
                    ColorAnimation {
                        duration: 200
                    }
                }

                transform: Translate {
                    id: shakeOffset
                }

                SequentialAnimation {
                    id: shake
                    NumberAnimation {
                        target: shakeOffset
                        property: "x"
                        to: -14
                        duration: 50
                    }
                    NumberAnimation {
                        target: shakeOffset
                        property: "x"
                        to: 12
                        duration: 70
                    }
                    NumberAnimation {
                        target: shakeOffset
                        property: "x"
                        to: -8
                        duration: 70
                    }
                    NumberAnimation {
                        target: shakeOffset
                        property: "x"
                        to: 0
                        duration: 60
                    }
                }

                Connections {
                    target: LockService
                    function onStatusChanged() {
                        if (LockService.status === "failed") {
                            input.text = "";
                            shake.restart();
                        }
                    }
                }

                TextInput {
                    id: input
                    anchors.left: parent.left
                    anchors.right: submit.left
                    anchors.leftMargin: 24
                    anchors.rightMargin: 8
                    anchors.verticalCenter: parent.verticalCenter
                    focus: true
                    enabled: LockService.status !== "busy" && LockService.status !== "done"
                    echoMode: TextInput.Password
                    passwordCharacter: "•"
                    color: Theme.text
                    selectionColor: Theme.primary
                    selectedTextColor: Theme.textOnPrimary
                    font.family: Theme.fontText
                    font.pixelSize: 18
                    font.letterSpacing: 2
                    clip: true

                    Component.onCompleted: forceActiveFocus()
                    // Disabled while checking: the focus comes back after
                    onEnabledChanged: if (enabled)
                        forceActiveFocus()
                    onTextEdited: if (LockService.status === "failed")
                        LockService.status = "idle"
                    onAccepted: if (text !== "")
                        LockService.unlock(text)
                    Keys.onEscapePressed: text = ""

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        visible: input.text === ""
                        text: LockService.status === "failed" ? (LockService.message || "Wrong password") : "Password"
                        color: LockService.status === "failed" ? Theme.error : Theme.textMuted
                        font.family: Theme.fontText
                        font.pixelSize: 16
                        font.letterSpacing: 0
                    }
                }

                // Arrow, or a spinner while PAM checks the password
                Rectangle {
                    id: submit
                    readonly property bool busy: LockService.status === "busy" || LockService.status === "done"

                    anchors.right: parent.right
                    anchors.rightMargin: 6
                    anchors.verticalCenter: parent.verticalCenter
                    width: 40
                    height: 40
                    radius: 20
                    color: input.text !== "" || busy ? Theme.primary : "transparent"
                    Behavior on color {
                        ColorAnimation {
                            duration: 150
                        }
                    }

                    Icon {
                        id: submitIcon
                        anchors.centerIn: parent
                        text: submit.busy ? "progress_activity" : "arrow_forward"
                        size: 22
                        color: input.text !== "" || submit.busy ? Theme.textOnPrimary : Theme.textMuted
                        // Spinning text is jagged: drawn into a smoothed,
                        // multisampled layer while it turns
                        layer.enabled: submit.busy
                        layer.smooth: true
                        layer.samples: 4
                        antialiasing: true

                        RotationAnimation on rotation {
                            running: submit.busy
                            from: 0
                            to: 360
                            duration: 900
                            loops: Animation.Infinite
                            // The arrow comes back upright
                            onStopped: submitIcon.rotation = 0
                        }
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: if (input.text !== "")
                            LockService.unlock(input.text)
                    }
                }
            }

            // ------------------------------------------------ power

            // First click arms a button (colored, with its name), the second
            // runs it; a click elsewhere or 3 s disarm it
            Row {
                id: powerRow
                property string armed: ""

                anchors.right: parent.right
                anchors.bottom: parent.bottom
                anchors.margins: 40
                spacing: 10

                Timer {
                    id: disarm
                    interval: 3000
                    onTriggered: powerRow.armed = ""
                }

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    rightPadding: 6
                    text: ({
                            poweroff: "Shut down?",
                            reboot: "Reboot?",
                            suspend: "Suspend?"
                        })[powerRow.armed] ?? ""
                    color: Theme.text
                    font.family: Theme.fontText
                    font.pixelSize: 15
                    font.weight: Font.Medium
                    style: Text.Outline
                    styleColor: Qt.alpha("black", 0.3)
                }

                Repeater {
                    model: [
                        {
                            action: "suspend",
                            glyph: "bedtime",
                            tone: Theme.primary
                        },
                        {
                            action: "reboot",
                            glyph: "restart_alt",
                            tone: Theme.warningColor
                        },
                        {
                            action: "poweroff",
                            glyph: "power_settings_new",
                            tone: Theme.error
                        }
                    ]

                    Rectangle {
                        id: btn
                        required property var modelData
                        readonly property bool armed: powerRow.armed === modelData.action

                        width: 44
                        height: 44
                        radius: 22
                        color: armed ? modelData.tone : hover.hovered ? Qt.alpha(Theme.surface, 0.95) : Qt.alpha(Theme.surface, 0.75)
                        Behavior on color {
                            ColorAnimation {
                                duration: 150
                            }
                        }

                        Icon {
                            anchors.centerIn: parent
                            text: btn.modelData.glyph
                            size: 22
                            color: btn.armed ? Theme.textOnPrimary : Theme.text
                        }

                        HoverHandler {
                            id: hover
                            cursorShape: Qt.PointingHandCursor
                        }
                        TapHandler {
                            onTapped: {
                                if (btn.armed) {
                                    powerRow.armed = "";
                                    Quickshell.execDetached(["systemctl", btn.modelData.action]);
                                } else {
                                    powerRow.armed = btn.modelData.action;
                                    disarm.restart();
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
