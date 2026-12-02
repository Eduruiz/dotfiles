// Ported from lyne-dots (https://github.com/caioax/lyne-dots, GPL-3.0), adapted for casquinha.
pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import qs.services
import qs.components

// The whole notification history, as the bell's popup shows it: a header
// with do not disturb and clear, then the conversations
Item {
    id: root

    property real availableHeight: 0

    signal closeWindow

    implicitHeight: main.implicitHeight

    // ---- Keyboard ----
    // ↑/↓ (k/j) select, →/l/Space expand, ←/h collapse, Tab the chips,
    // Enter the chip (or the app's default action), R reply, Del/X dismiss,
    // C clear all, D do not disturb, Esc close
    // The selection follows the conversation (its key), not a position: the
    // list reorders as notifications come and go
    readonly property var keys: NotificationService.conversationKeys
    property string selectedKey: ""
    readonly property int selectedIndex: keys.indexOf(selectedKey)

    // Gone (dismissed elsewhere, expired): fall back to the first one
    onKeysChanged: if (selectedKey !== "" && selectedIndex < 0)
        selectedKey = keys[0] ?? ""

    // Opened on a conversation (a popup's click): start there
    function resetSelection(): void {
        selectedKey = keys.includes(NotificationService.focusKey) ? NotificationService.focusKey : (keys[0] ?? "");
    }

    function select(step: int): void {
        if (keys.length === 0)
            return;
        const i = selectedIndex < 0 ? 0 : Math.max(0, Math.min(keys.length - 1, selectedIndex + step));
        selectedKey = keys[i];
    }

    // Like a mail client: the next one takes its place, or the one above
    // when it was the last
    function dismissSelected(): void {
        const i = selectedIndex;
        if (i < 0)
            return;
        const gone = selectedKey;
        selectedKey = keys[i + 1] ?? keys[i - 1] ?? "";
        NotificationService.dismissConversation(gone);
    }

    Keys.onPressed: event => {
        const key = ({
                [Qt.Key_H]: Qt.Key_Left,
                [Qt.Key_J]: Qt.Key_Down,
                [Qt.Key_K]: Qt.Key_Up,
                [Qt.Key_L]: Qt.Key_Right
            })[event.key] ?? event.key;
        const conv = list.selectedConversation();
        switch (key) {
        case Qt.Key_Escape:
            root.closeWindow();
            break;
        case Qt.Key_Down:
            root.select(1);
            break;
        case Qt.Key_Up:
            root.select(-1);
            break;
        case Qt.Key_Right:
            if (conv)
                conv.expanded = true;
            break;
        case Qt.Key_Left:
            if (conv)
                conv.expanded = false;
            break;
        case Qt.Key_Space:
            if (conv)
                conv.expanded = !conv.expanded;
            break;
        case Qt.Key_Tab:
        case Qt.Key_Backtab:
            conv?.cycleChip(key === Qt.Key_Tab ? 1 : -1);
            break;
        case Qt.Key_Return:
        case Qt.Key_Enter:
            conv?.activate();
            break;
        case Qt.Key_R:
            conv?.focusReply();
            break;
        case Qt.Key_Delete:
        case Qt.Key_X:
            root.dismissSelected();
            break;
        case Qt.Key_C:
            NotificationService.clearAll();
            break;
        case Qt.Key_D:
            NotificationService.toggleDnd();
            break;
        default:
            return;
        }
        event.accepted = true;
    }

    ColumnLayout {
        id: main
        anchors.left: parent.left
        anchors.right: parent.right
        spacing: Theme.spacing

        PageHeader {
            id: header

            Layout.bottomMargin: Theme.padding
            showBack: false
            // md-bell_off / md-bell
            icon: NotificationService.dndEnabled ? "notifications_off" : "notifications"
            title: "Notifications"
            subtitle: {
                const count = NotificationService.count;
                const apps = NotificationService.groupNames.length;
                const text = count === 0 ? "Nothing new" : `${count} ${count === 1 ? "notification" : "notifications"} · ${apps} ${apps === 1 ? "app" : "apps"}`;
                return NotificationService.dndEnabled ? `${text} · Do not disturb` : text;
            }

            // md-bell_sleep: do not disturb
            ActionButton {
                size: header.boxSize
                icon: "bedtime"
                baseColor: NotificationService.dndEnabled ? Theme.accentColor : Theme.surface1Color
                hoverColor: NotificationService.dndEnabled ? Qt.lighter(Theme.accentColor, 1.1) : Theme.surface2Color
                textColor: NotificationService.dndEnabled ? Theme.textReverseColor : Theme.textColor
                onClicked: NotificationService.toggleDnd()
            }

            // md-notification_clear_all
            ClearButton {
                visible: NotificationService.count > 0
                icon: "clear_all"
                text: "Clear"
                implicitHeight: header.boxSize
                onClicked: NotificationService.clearAll()
            }
        }

        NotificationList {
            id: list
            visible: NotificationService.count > 0
            Layout.fillWidth: true
            selectedKey: root.selectedKey
            onReplyLeft: root.forceActiveFocus()
            maxHeight: root.availableHeight - header.implicitHeight - header.Layout.bottomMargin - main.spacing
            onActionTriggered: root.closeWindow()
        }

        Card {
            visible: NotificationService.count === 0
            Layout.fillWidth: true

            // md-bell_outline
            Text {
                Layout.alignment: Qt.AlignHCenter
                Layout.topMargin: Theme.spacing
                text: "notifications_none"
                font.family: Theme.fontIcon
                font.pixelSize: Theme.fontSizeIcon
                color: Theme.subtextColor
            }

            Text {
                Layout.alignment: Qt.AlignHCenter
                Layout.bottomMargin: Theme.spacing
                text: "No notifications"
                font.family: Theme.font
                font.pixelSize: Theme.fontSizeSmall
                color: Theme.subtextColor
            }
        }

        Flow {
            Layout.fillWidth: true
            Layout.topMargin: Theme.padding
            spacing: 12
            KeyHint {
                visible: NotificationService.count > 0
                keys: "↑↓ jk"
                label: "Select"
            }
            KeyHint {
                visible: NotificationService.count > 0
                keys: "Space"
                label: "Expand"
            }
            KeyHint {
                visible: NotificationService.count > 0
                keys: "Tab ⏎"
                label: "Actions"
            }
            KeyHint {
                visible: NotificationService.count > 0
                keys: "R"
                label: "Reply"
            }
            KeyHint {
                visible: NotificationService.count > 0
                keys: "X"
                label: "Dismiss"
            }
            KeyHint {
                visible: NotificationService.count > 0
                keys: "C"
                label: "Clear"
            }
            KeyHint {
                keys: "D"
                label: "Do not disturb"
            }
        }
    }
}
