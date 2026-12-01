// Ported from lyne-dots (https://github.com/caioax/lyne-dots, GPL-3.0), adapted for casquinha.
pragma ComponentBehavior: Bound
import QtQuick
import qs.services
import qs.components

// Inline reply field (chat apps that support org.freedesktop.Notifications inline-reply)
QsTextField {
    id: root

    readonly property bool inputFocused: focused
    // Clicking the field gives it focus even while its window has no
    // keyboard; the popup overlay uses this to ask for keyboard focus
    readonly property bool wantsKeyboard: input.focus

    signal submitted(string text)

    function submit() {
        const value = text.trim();
        if (value === "")
            return;
        root.submitted(value);
        text = "";
    }

    compact: true
    placeholder: "Reply"
    rightInset: sendButton.width
    catchEscape: true
    onEscapePressed: input.focus = false
    onAccepted: submit()
    // Clicking another window takes the keyboard away: drop the request
    onFocusedChanged: {
        if (!focused)
            input.focus = false;
    }

    NotificationIconButton {
        id: sendButton

        anchors.right: parent.right
        anchors.rightMargin: Theme.padding
        anchors.verticalCenter: parent.verticalCenter
        icon: "send"
        iconColor: root.text.trim() !== "" ? Theme.accentColor : Theme.subtextColor
        onClicked: root.submit()
    }
}
