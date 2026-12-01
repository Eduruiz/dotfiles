// Ported from lyne-dots (https://github.com/caioax/lyne-dots, GPL-3.0), adapted for casquinha.
pragma ComponentBehavior: Bound
import QtQuick
import qs.services

// Text field of the shell: a box that shows an accent border while focused,
// with a placeholder while empty. `input` is the TextInput, for key handlers;
// `compact` is the small one of inline editors (the hex of a color). The
// insets leave room for icons drawn over the box (QsSearchField). Escape
// goes on to the window (closing it or a dialog) unless `catchEscape`: then
// the field keeps it and emits escapePressed
Rectangle {
    id: root

    property alias text: input.text
    property string placeholder
    property alias echoMode: input.echoMode
    property alias validator: input.validator
    property alias maximumLength: input.maximumLength
    property alias input: input
    property bool compact: false
    property color textColor: Theme.textColor
    property real leftInset: 0
    property real rightInset: 0
    property bool catchEscape: false
    readonly property bool focused: input.activeFocus

    signal accepted
    signal editingFinished
    signal textEdited
    signal escapePressed
    // Every key the field doesn't take itself (arrows for a list, ...): set
    // event.accepted to keep it from the TextInput
    signal keyPressed(var event)

    function focusInput(): void {
        input.forceActiveFocus();
    }

    function selectAll(): void {
        input.selectAll();
    }

    implicitWidth: Theme.fontSizeNormal * 16
    implicitHeight: Theme.fontSizeIconSmall + Theme.padding * (compact ? 2 : 3)
    radius: Theme.radius
    color: Theme.surface1Color
    border.width: input.activeFocus ? 1 : 0
    border.color: Qt.alpha(Theme.accentColor, 0.6)

    TextInput {
        id: input

        anchors.fill: parent
        anchors.leftMargin: Theme.padding * 2 + root.leftInset
        anchors.rightMargin: Theme.padding * 2 + root.rightInset
        verticalAlignment: TextInput.AlignVCenter
        clip: true
        font.family: Theme.font
        font.pixelSize: root.compact ? Theme.fontSizeSmall : Theme.fontSizeNormal
        color: root.textColor
        selectionColor: Qt.alpha(Theme.accentColor, 0.4)
        selectByMouse: true
        onAccepted: root.accepted()
        onEditingFinished: root.editingFinished()
        onTextEdited: root.textEdited()
        // Before the window's shortcuts see it
        Keys.onShortcutOverride: event => event.accepted = event.key === Qt.Key_Escape && root.catchEscape
        Keys.onEscapePressed: event => {
            event.accepted = root.catchEscape;
            if (root.catchEscape)
                root.escapePressed();
        }
        Keys.onPressed: event => root.keyPressed(event)

        Text {
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width
            elide: Text.ElideRight
            visible: input.text === "" && input.preeditText === ""
            text: root.placeholder
            font: input.font
            color: Theme.subtextColor
        }
    }

    // A click anywhere in the box focuses the field; the TextInput handles
    // the clicks after that
    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.IBeamCursor
        enabled: !input.activeFocus
        onClicked: input.forceActiveFocus()
    }
}
