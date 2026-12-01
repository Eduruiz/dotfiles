// Ported from lyne-dots (https://github.com/caioax/lyne-dots, GPL-3.0), adapted for casquinha.
pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import qs.services
import qs.components

Item {
    id: root

    property string targetSsid: ""
    readonly property bool valid: input.text.length >= 8
    readonly property int controlSize: Theme.fontSizeIconSmall * 2

    signal cancelled
    signal connectClicked(string password)

    function submit() {
        if (!valid)
            return;
        root.connectClicked(input.text);
        input.text = "";
    }

    Layout.fillWidth: true
    implicitHeight: main.implicitHeight

    onVisibleChanged: {
        input.text = "";
        input.showPassword = false;
        if (visible)
            input.focusInput();
    }
    // The window creates the page when it's shown
    Component.onCompleted: input.focusInput()

    ColumnLayout {
        id: main

        anchors.left: parent.left
        anchors.right: parent.right
        spacing: Theme.spacing

        PageHeader {
            Layout.bottomMargin: Theme.padding
            icon: "lock"
            title: "Password required"
            subtitle: root.targetSsid
            onBackClicked: root.cancelled()
        }

        Card {
            Layout.fillWidth: true
            spacing: Theme.spacing + Theme.padding

            Text {
                Layout.fillWidth: true
                text: "Enter the password for <b>" + root.targetSsid + "</b>"
                textFormat: Text.StyledText
                font.family: Theme.font
                font.pixelSize: Theme.fontSizeSmall
                color: Theme.subtextColor
                wrapMode: Text.Wrap
            }

            // Password field
            QsTextField {
                id: input

                property bool showPassword: false

                Layout.fillWidth: true
                implicitHeight: root.controlSize
                echoMode: showPassword ? TextInput.Normal : TextInput.Password
                input.passwordCharacter: "•"
                placeholder: "Password"
                rightInset: eyeButton.width
                catchEscape: true
                onEscapePressed: root.cancelled()
                onAccepted: root.submit()

                ActionButton {
                    id: eyeButton

                    anchors.right: parent.right
                    anchors.rightMargin: Theme.padding
                    anchors.verticalCenter: parent.verticalCenter
                    size: root.controlSize - Theme.padding * 2
                    icon: input.showPassword ? "visibility_off" : "visibility"
                    iconSize: Theme.fontSizeNormal
                    baseColor: Qt.alpha(hoverColor, 0)
                    textColor: Theme.subtextColor
                    hoverTextColor: Theme.textColor
                    onClicked: input.showPassword = !input.showPassword
                }
            }

            Text {
                visible: input.text.length > 0 && !root.valid
                text: "At least 8 characters"
                font.family: Theme.font
                font.pixelSize: Theme.fontSizeSmall
                color: Theme.warningColor
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: Theme.spacing

                ActionButton {
                    Layout.fillWidth: true
                    size: root.controlSize
                    icon: "close"
                    text: "Cancel"
                    textColor: Theme.subtextColor
                    onClicked: root.cancelled()
                }

                ActionButton {
                    Layout.fillWidth: true
                    size: root.controlSize
                    icon: "wifi"
                    text: "Connect"
                    opacity: root.valid ? 1 : 0.5
                    baseColor: Theme.accentColor
                    hoverColor: root.valid ? Qt.lighter(Theme.accentColor, 1.1) : Theme.accentColor
                    textColor: Theme.textReverseColor
                    onClicked: root.submit()
                }
            }
        }
    }
}
