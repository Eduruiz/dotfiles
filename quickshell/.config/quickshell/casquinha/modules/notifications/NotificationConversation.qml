// Ported from lyne-dots (https://github.com/caioax/lyne-dots, GPL-3.0), adapted for casquinha.
pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.services
import qs.components

// One conversation of the history (an app's notifications with the same
// summary: a chat's sender, a recurring alert): the picture on the left with
// the app as a badge, "Name • time" on top and the newest message below; the
// pill on the right (count and chevron) or a click opens all of them, oldest
// first, with the newest one's actions and reply. The X (on hover)
// dismisses the conversation.
Item {
    id: root

    required property string key
    property bool expanded: false
    // Keyboard selection (history): highlighted, and which chip Enter presses
    property bool selected: false
    property int chipIndex: -1

    signal actionTriggered
    // The reply field gave the keyboard back (Esc)
    signal replyLeft

    onSelectedChanged: if (!selected)
        chipIndex = -1
    onExpandedChanged: if (!expanded)
        chipIndex = -1

    // Enter: the highlighted chip, else the app's default action
    function activate(): void {
        const n = live ?? newest;
        if (!n)
            return;
        if (chipIndex >= 0 && chipIndex < actions.length)
            n.invokeAction(actions[chipIndex]);
        else
            n.activate();
        actionTriggered();
    }

    // Tab / Shift+Tab: cycles the chips (opening the conversation)
    function cycleChip(step: int): void {
        if (actions.length === 0)
            return;
        expanded = true;
        chipIndex = chipIndex < 0 ? (step > 0 ? 0 : actions.length - 1) : (chipIndex + step + actions.length) % actions.length;
    }

    // R: opens the conversation and puts the keyboard in the reply field
    function focusReply(): bool {
        if (!(live?.hasInlineReply ?? false))
            return false;
        expanded = true;
        reply.input.forceActiveFocus();
        return true;
    }

    // Newest first
    readonly property var notifs: NotificationService.conversationOf(key)
    readonly property var newest: notifs.length > 0 ? notifs[0] : null
    // The one still on D-Bus: its actions and reply serve the conversation
    readonly property var live: notifs.find(n => !n.frozen) ?? null
    readonly property bool critical: notifs.some(n => n.isCritical)
    readonly property int collapsedCount: 1
    // Oldest first, like a chat
    readonly property var shown: (expanded ? notifs : notifs.slice(0, collapsedCount)).slice().reverse()
    readonly property var actions: live ? live.listedActions : []
    readonly property bool hasMore: notifs.length > collapsedCount
    readonly property bool expandable: expanded || hasMore || truncated || actions.length > 0 || (live?.hasInlineReply ?? false)
    // Messages cut short right now (each one counts itself in and out)
    property int truncatedCount: 0
    readonly property bool truncated: truncatedCount > 0

    // Opening and closing ease the height; clipped only meanwhile, so the
    // hover highlight can bleed out at rest
    implicitHeight: layout.implicitHeight
    clip: heightAnim.running

    Behavior on implicitHeight {
        NumberAnimation {
            id: heightAnim
            duration: Theme.animDuration
            easing.type: Easing.OutCubic
        }
    }

    HoverHandler {
        id: hover
    }

    // Hover highlight, bleeding into the card padding
    Rectangle {
        anchors.fill: parent
        anchors.margins: -Theme.padding
        radius: Theme.radius
        color: Theme.surface1Color
        opacity: hover.hovered || root.selected ? 0.6 : 0
        border.width: root.selected ? 1 : 0
        border.color: Qt.alpha(Theme.accentColor, 0.5)

        Behavior on opacity {
            NumberAnimation {
                duration: Theme.animDurationShort
            }
        }
    }

    MouseArea {
        anchors.fill: parent
        enabled: root.expandable
        cursorShape: Qt.PointingHandCursor
        onClicked: root.expanded = !root.expanded
    }

    RowLayout {
        id: layout

        width: parent.width
        spacing: Theme.spacing + Theme.padding

        NotificationIcon {
            visible: root.newest !== null
            Layout.alignment: Qt.AlignTop
            notif: root.newest
        }

        // A Column (not a ColumnLayout) so wrapped text reports its real height
        Column {
            id: texts

            Layout.fillWidth: true
            Layout.alignment: Qt.AlignTop
            spacing: Math.round(Theme.padding / 2)

            // ========== HEADER: Name • time (the badge shows the app) ==========
            RowLayout {
                width: texts.width
                spacing: Theme.padding

                Text {
                    id: name
                    Layout.fillWidth: true
                    // Rounded up: a fraction short and the bold text elides
                    Layout.maximumWidth: Math.ceil(implicitWidth) + 1
                    visible: text !== ""
                    text: root.newest?.summary ?? ""
                    textFormat: Text.StyledText
                    font.family: Theme.font
                    font.pixelSize: Theme.fontSizeNormal
                    font.bold: true
                    color: root.critical ? Theme.errorColor : Theme.textColor
                    elide: Text.ElideRight
                }

                Text {
                    Layout.minimumWidth: implicitWidth
                    text: (name.visible ? "• " : (root.newest?.appName ?? "") + " • ") + (root.newest ? NotificationService.relativeTime(root.newest.time) : "")
                    font.family: Theme.font
                    font.pixelSize: Theme.fontSizeSmall
                    color: Theme.subtextColor
                }

                Item {
                    Layout.fillWidth: true
                }

                // The X (on hover): the line keeps its room, so nothing moves when it
                // shows, and the messages below use the whole width
                Item {
                    Layout.preferredWidth: closeButton.implicitWidth

                    // md-close: dismisses the whole conversation
                    MenuButton {
                        id: closeButton

                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        icon: "close"
                        danger: true
                        visible: hover.hovered || root.selected
                        onClicked: NotificationService.dismissConversation(root.key)
                    }
                }
            }

            // ========== MESSAGES ==========
            Repeater {
                model: ScriptModel {
                    values: root.shown
                }

                Message {
                    required property var modelData
                    width: texts.width
                    notif: modelData
                }
            }

            // Chips below the messages, with a little air above them
            Item {
                visible: root.expanded && root.actions.length > 0
                width: texts.width
                height: chips.implicitHeight + Theme.padding

                NotificationActions {
                    id: chips
                    anchors.bottom: parent.bottom
                    notif: root.live ?? root.newest
                    includeDefault: true
                    compact: true
                    highlighted: root.chipIndex
                    onTriggered: root.actionTriggered()
                }
            }

            NotificationReply {
                id: reply
                visible: root.expanded && (root.live?.hasInlineReply ?? false)
                onEscapePressed: root.replyLeft()
                width: texts.width
                placeholder: root.live?.inlineReplyPlaceholder || "Reply"
                onSubmitted: text => {
                    root.live.sendReply(text);
                    root.actionTriggered();
                }
            }
        }

        NotificationPill {
            visible: root.expandable
            Layout.alignment: Qt.AlignTop
            // Level with the picture's middle, open or closed: it doesn't jump
            Layout.topMargin: Math.max(0, Math.round((Theme.notifImageSize - implicitHeight) / 2))
            count: root.notifs.length
            expanded: root.expanded
            onClicked: root.expanded = !root.expanded
        }
    }

    // One message: its text (or its summary when it has none)
    component Message: Text {
        id: message

        required property var notif

        visible: text !== ""
        text: notif.body !== "" ? notif.body : (root.newest?.summary === notif.summary ? "" : notif.summary)
        textFormat: Text.StyledText
        font.family: Theme.font
        font.pixelSize: Theme.fontSizeSmall
        color: Theme.subtextColor
        linkColor: Theme.accentColor
        wrapMode: Text.Wrap
        maximumLineCount: root.expanded ? undefined : 1
        elide: Text.ElideRight
        onLinkActivated: link => Qt.openUrlExternally(link)
        onTruncatedChanged: root.truncatedCount += truncated ? 1 : -1
        Component.onDestruction: if (truncated)
            root.truncatedCount--

        HoverHandler {
            cursorShape: message.hoveredLink !== "" ? Qt.PointingHandCursor : Qt.ArrowCursor
        }
    }
}
