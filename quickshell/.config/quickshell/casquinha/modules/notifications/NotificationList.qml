// Ported from lyne-dots (https://github.com/caioax/lyne-dots, GPL-3.0), adapted for casquinha.
pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls
import Quickshell
import qs.services
import qs.components

// Notification history: one card per conversation, scrolling once taller
// than maxHeight (the bell's popup)
Item {
    id: root

    // 0 = no limit
    property real maxHeight: 0

    // Keyboard selection (from NotificationHistory)
    property string selectedKey: ""

    signal actionTriggered
    signal replyLeft

    // The selected conversation, for the history's keyboard handling
    function selectedConversation(): var {
        for (let i = 0; i < cardRepeater.count; i++) {
            const c = cardRepeater.itemAt(i);
            if (c && c.modelData === selectedKey)
                return c.conversation;
        }
        return null;
    }

    // Brings the selected card into view (now and after it grows)
    function revealSelected(): void {
        for (let i = 0; i < cardRepeater.count; i++) {
            const c = cardRepeater.itemAt(i);
            if (c && c.modelData === selectedKey) {
                const top = c.y, bottom = c.y + c.height;
                if (top < flick.contentY)
                    flick.contentY = top;
                else if (bottom > flick.contentY + flick.height)
                    flick.contentY = Math.min(bottom - flick.height, flick.contentHeight - flick.height);
                return;
            }
        }
    }
    onSelectedKeyChanged: revealSelected()

    // Room inside each card, as a Card has
    readonly property int inset: Theme.padding * 2

    implicitHeight: maxHeight > 0 ? Math.min(cards.implicitHeight, maxHeight) : cards.implicitHeight

    // Waits for the card's expand animation, then scrolls it into view
    Timer {
        id: scrollTimer

        property Item target

        interval: Theme.animDuration
        onTriggered: {
            if (target)
                flick.contentY = Math.max(0, Math.min(target.y, flick.contentHeight - flick.height));
        }
    }

    Timer {
        id: revealLater
        interval: Theme.animDuration + 20
        onTriggered: root.revealSelected()
    }

    Flickable {
        id: flick

        anchors.fill: parent
        contentHeight: cards.implicitHeight
        boundsBehavior: Flickable.StopAtBounds
        clip: true

        ScrollBar.vertical: QsScrollBar {}

        // Flickable + Column (not ListView): cards change height when they
        // expand, and a Column always relayouts for that
        Column {
            id: cards

            width: flick.width
            spacing: Theme.spacing

            Repeater {
                id: cardRepeater
                model: ScriptModel {
                    values: NotificationService.conversationKeys
                }

                Rectangle {
                    id: card

                    required property string modelData
                    readonly property alias conversation: conversation

                    // Opened on this conversation: expand it and bring it
                    // into view once it has grown
                    function focusIfAsked(): void {
                        if (modelData !== NotificationService.focusKey)
                            return;
                        conversation.expanded = true;
                        scrollTimer.target = card;
                        scrollTimer.restart();
                    }

                    Component.onCompleted: focusIfAsked()

                    Connections {
                        target: NotificationService

                        function onFocusKeyChanged(): void {
                            card.focusIfAsked();
                        }
                    }

                    width: cards.width
                    height: conversation.implicitHeight + root.inset * 2
                    radius: Theme.radiusLarge
                    color: Theme.cardColor

                    NotificationConversation {
                        id: conversation
                        x: root.inset
                        y: root.inset
                        width: parent.width - root.inset * 2
                        key: card.modelData
                        selected: card.modelData === root.selectedKey
                        onActionTriggered: root.actionTriggered()
                        onReplyLeft: root.replyLeft()
                        // Growing (expanded by keyboard) may push it out of view
                        onImplicitHeightChanged: if (selected)
                            revealLater.restart()
                    }
                }
            }
        }
    }
}
