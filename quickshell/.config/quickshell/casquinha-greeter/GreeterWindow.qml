pragma ComponentBehavior: Bound

// One monitor of the login screen. Every monitor gets the wallpaper; the
// primary one also gets the clock, weather, password field and power buttons.

import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Wayland

PanelWindow {
    id: win

    required property var greeter
    property bool primary: false

    readonly property Colors colors: Colors {
        palette: win.greeter.palette
    }

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "casquinha-greeter"
    WlrLayershell.keyboardFocus: primary ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    color: "black"

    // Everything fades to black once the password is accepted
    Item {
        id: stage
        anchors.fill: parent
        opacity: win.greeter.status === "done" ? 0 : 1
        Behavior on opacity {
            NumberAnimation {
                duration: 400
                easing.type: Easing.InCubic
            }
        }

        Image {
            anchors.fill: parent
            source: win.greeter.wallpaper
            // casquinha's wallpaper.fill (cover | contain | stretch | center)
            fillMode: ({
                    contain: Image.PreserveAspectFit,
                    stretch: Image.Stretch,
                    center: Image.Pad
                })[win.greeter.data.fill ?? ""] ?? Image.PreserveAspectCrop
            asynchronous: true
            cache: false
            sourceSize: win.greeter.data.fill === "center" ? undefined : Qt.size(win.width, win.height)
            opacity: status === Image.Ready ? 1 : 0
            Behavior on opacity {
                NumberAnimation {
                    duration: 600
                    easing.type: Easing.OutCubic
                }
            }
        }

        Loader {
            anchors.fill: parent
            active: win.primary
            sourceComponent: content
        }
    }

    Component {
        id: content

        Item {
            // Clicks on the background (under everything else) disarm the
            // power buttons and give the keyboard back to the password field
            MouseArea {
                anchors.fill: parent
                onClicked: {
                    powerRow.armed = "";
                    input.forceActiveFocus();
                }
            }

            // ------------------------------------------------ clock + weather

            Item {
                id: info
                anchors.left: parent.left
                anchors.top: parent.top
                anchors.margins: 56
                width: infoColumn.width
                height: infoColumn.height

                Column {
                    id: infoColumn
                    spacing: 2

                    Text {
                        id: clock
                        text: Qt.formatTime(now.date, "HH:mm")
                        color: win.colors.text
                        font.family: win.colors.font
                        font.pixelSize: 88
                        font.weight: Font.DemiBold
                    }
                    Text {
                        text: Qt.formatDate(now.date, "dddd, MMMM d")
                        color: win.colors.text
                        font.family: win.colors.font
                        font.pixelSize: 22
                        font.weight: Font.Medium
                    }
                    Row {
                        visible: win.greeter.weather !== null
                        spacing: 8
                        topPadding: 10

                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: win.greeter.weather ? win.weatherIcon(win.greeter.weather.code, win.greeter.weather.isDay) : ""
                            color: win.colors.text
                            font.family: win.colors.fontIcon
                            font.pixelSize: 24
                        }
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: win.greeter.weather ? `${win.greeter.weather.temp}°  ${win.greeter.weatherPlace?.name ?? ""}` : ""
                            color: win.colors.text
                            font.family: win.colors.font
                            font.pixelSize: 18
                        }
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
                id: now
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
                color: Qt.alpha(win.colors.surface, 0.88)
                border.width: 2
                border.color: win.greeter.status === "failed" ? win.colors.error : input.activeFocus ? Qt.alpha(win.colors.primary, 0.6) : "transparent"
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
                    loops: 1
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
                    target: win.greeter
                    function onStatusChanged() {
                        if (win.greeter.status === "failed") {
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
                    enabled: win.greeter.status !== "busy" && win.greeter.status !== "done"
                    echoMode: TextInput.Password
                    passwordCharacter: "•"
                    color: win.colors.text
                    selectionColor: win.colors.primary
                    selectedTextColor: win.colors.textOnPrimary
                    font.family: win.colors.font
                    font.pixelSize: 18
                    font.letterSpacing: 2
                    clip: true

                    Component.onCompleted: forceActiveFocus()
                    onTextEdited: if (win.greeter.status === "failed")
                        win.greeter.status = "idle"
                    onAccepted: if (text !== "")
                        win.greeter.login(text)
                    Keys.onEscapePressed: {
                        if (win.greeter.testMode)
                            Qt.quit();
                        else
                            text = "";
                    }

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        visible: input.text === ""
                        text: win.greeter.status === "failed" ? (win.greeter.message || "Wrong password") : "Password"
                        color: win.greeter.status === "failed" ? win.colors.error : win.colors.textMuted
                        font.family: win.colors.font
                        font.pixelSize: 16
                        font.letterSpacing: 0
                    }
                }

                // Arrow, or a spinner while greetd checks the password
                Rectangle {
                    id: submit
                    anchors.right: parent.right
                    anchors.rightMargin: 6
                    anchors.verticalCenter: parent.verticalCenter
                    width: 40
                    height: 40
                    radius: 20
                    color: input.text !== "" || busy ? win.colors.primary : "transparent"
                    Behavior on color {
                        ColorAnimation {
                            duration: 150
                        }
                    }

                    readonly property bool busy: win.greeter.status === "busy" || win.greeter.status === "done"

                    Text {
                        id: submitIcon
                        anchors.centerIn: parent
                        text: submit.busy ? "progress_activity" : "arrow_forward"
                        color: input.text !== "" || submit.busy ? win.colors.textOnPrimary : win.colors.textMuted
                        font.family: win.colors.fontIcon
                        font.pixelSize: 22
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
                            win.greeter.login(input.text)
                    }
                }
            }

            // ------------------------------------------------ power

            // First click arms a button (colored, with its name), the second
            // runs it; a click elsewhere or 3 s disarm it
            Row {
                id: powerRow
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                anchors.margins: 40
                spacing: 10

                property string armed: ""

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
                    color: win.colors.text
                    font.family: win.colors.font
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
                            tone: "primary"
                        },
                        {
                            action: "reboot",
                            glyph: "restart_alt",
                            tone: "warning"
                        },
                        {
                            action: "poweroff",
                            glyph: "power_settings_new",
                            tone: "error"
                        }
                    ]

                    Rectangle {
                        id: btn
                        required property var modelData
                        readonly property bool armed: powerRow.armed === modelData.action
                        readonly property color tone: win.colors[modelData.tone]

                        width: 44
                        height: 44
                        radius: 22
                        color: armed ? tone : hover.hovered ? Qt.alpha(win.colors.surface, 0.95) : Qt.alpha(win.colors.surface, 0.75)
                        Behavior on color {
                            ColorAnimation {
                                duration: 150
                            }
                        }

                        Text {
                            anchors.centerIn: parent
                            text: btn.modelData.glyph
                            color: btn.armed ? win.colors.textOnPrimary : win.colors.text
                            font.family: win.colors.fontIcon
                            font.pixelSize: 22
                        }

                        HoverHandler {
                            id: hover
                            cursorShape: Qt.PointingHandCursor
                        }
                        TapHandler {
                            onTapped: {
                                if (btn.armed) {
                                    powerRow.armed = "";
                                    if (win.greeter.testMode)
                                        console.log("[greeter] test mode: would run systemctl", btn.modelData.action);
                                    else
                                        win.greeter.power(btn.modelData.action);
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

    // WMO weather code → Material Symbols (same mapping as casquinha)
    function weatherIcon(code: int, isDay: bool): string {
        if (code === 0)
            return isDay ? "clear_day" : "clear_night";
        if (code <= 2)
            return isDay ? "partly_cloudy_day" : "partly_cloudy_night";
        if (code === 3)
            return "cloud";
        if (code === 45 || code === 48)
            return "foggy";
        if (code === 65 || code === 82)
            return "rainy_heavy";
        if (code >= 51 && code <= 57)
            return "rainy_light";
        if ((code >= 61 && code <= 67) || (code >= 80 && code <= 82))
            return "rainy";
        if ((code >= 71 && code <= 77) || code === 85 || code === 86)
            return "weather_snowy";
        if (code >= 95)
            return "thunderstorm";
        return "cloud";
    }
}
