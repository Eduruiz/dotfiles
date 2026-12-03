// Ported from lyne-dots (https://github.com/caioax/lyne-dots, GPL-3.0), adapted for casquinha.
pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets
import qs.services
import qs.components

// Toast shown at the top right. Click runs the default action, right/middle
// click dismisses, swiping right sends it to the history.
Item {
    id: root

    required property var modelData
    readonly property var notif: modelData
    readonly property color tint: notif.isCritical ? Theme.errorColor : Theme.accentColor
    readonly property bool wantsKeyboard: !privateMode && content.replyWantsKeyboard
    // casquinha: this monitor is being shared, the card shows only the app
    property bool privateMode: false

    // 1 = off screen to the right, 0 = in place. Slides in on creation and
    // out while the service plays the exit (notif.exiting)
    property real slide: 1
    property bool entered: false
    // casquinha: explicit animation instead of `Behavior on slide` (a Behavior
    // on a custom property crashes the Quickshell/Qt build from the repos).
    NumberAnimation {
        id: slideAnim
        target: root
        property: "slide"
        duration: Theme.animDurationLong
        easing.type: Easing.OutExpo
    }
    function slideTo(v) {
        slideAnim.stop();
        slideAnim.to = v;
        slideAnim.start();
    }
    Component.onCompleted: {
        slideTo(0);
        entered = true;
    }
    Connections {
        target: root.notif
        function onExitingChanged() {
            if (root.notif.exiting)
                root.slideTo(1);
        }
    }

    implicitWidth: Theme.notifWidth
    // Grows in and collapses out, so the cards below move smoothly
    implicitHeight: entered && !notif.exiting ? card.height + Theme.notifSpacing : 0
    // Only while growing in or collapsing out: at rest the shadow spills
    clip: height < card.height + Theme.notifSpacing

    Behavior on implicitHeight {
        // The card's own easing already moves it while opening or closing
        enabled: !cardHeightAnim.running
        NumberAnimation {
            duration: Theme.animDuration
            easing.type: Easing.OutQuad
        }
    }

    Binding {
        target: root.notif
        property: "held"
        // Opened (expanded), it stays until closed or collapsed
        value: hover.hovered || dragArea.drag.active || (!root.privateMode && (content.replyFocused || content.expanded))
    }

    // The card clips its children: its shadow follows it from outside
    Item {
        x: card.x
        y: card.y
        width: card.width
        height: card.height
        opacity: card.opacity
        transform: Translate {
            x: root.slide * card.width
        }

        PanelShadow {
            radius: card.radius
        }
    }

    ClippingRectangle {
        id: card

        width: parent.width
        height: (root.privateMode ? privateRow.implicitHeight : content.implicitHeight) + Theme.padding * 4

        // Opening and closing the conversation ease the card
        Behavior on height {
            enabled: root.entered
            NumberAnimation {
                id: cardHeightAnim
                duration: Theme.animDuration
                easing.type: Easing.OutCubic
            }
        }
        radius: Theme.radiusLarge
        color: Theme.backgroundTransparentColor
        // Only a critical notification has a border, in the error color
        border.width: root.notif.isCritical ? 1 : 0
        border.color: Theme.errorColor
        opacity: 1 - Math.min(1, Math.abs(x) / width + root.slide)
        transform: Translate {
            x: root.slide * card.width
        }

        Behavior on x {
            enabled: !dragArea.drag.active
            NumberAnimation {
                duration: Theme.animDuration
                easing.type: Easing.OutQuad
            }
        }

        HoverHandler {
            id: hover
        }

        MouseArea {
            id: dragArea

            property bool dragged: false

            anchors.fill: parent
            acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
            cursorShape: drag.active ? Qt.ClosedHandCursor : Qt.PointingHandCursor
            drag.target: card
            drag.axis: Drag.XAxis
            drag.minimumX: 0
            drag.maximumX: card.width
            drag.threshold: Theme.spacing

            onPressed: dragged = false
            onPositionChanged: {
                if (drag.active)
                    dragged = true;
            }
            onReleased: {
                if (card.x > card.width * 0.3)
                    root.notif.hidePopup();
                else
                    card.x = 0;
            }
            onClicked: mouse => {
                if (dragged)
                    return;
                // Left: the history, open on this conversation (its actions,
                // the default one included, are there)
                if (mouse.button === Qt.LeftButton) {
                    const key = NotificationService.conversationKey(root.notif);
                    const screen = root.QsWindow.window?.screen?.name ?? "";
                    NotificationService.showConversation(key, screen);
                } else
                    NotificationService.dismissConversation(NotificationService.conversationKey(root.notif));
            }
        }

        NotificationContent {
            id: content
            visible: !root.privateMode

            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.margins: Theme.padding * 2
            notif: root.notif
            closeShown: hover.hovered
            onCloseClicked: NotificationService.dismissConversation(NotificationService.conversationKey(root.notif))
        }

        // While the screen is shared: the app and its icon, nothing it said
        RowLayout {
            id: privateRow
            visible: root.privateMode
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.margins: Theme.padding * 2
            spacing: Theme.spacing + Theme.padding

            NotificationIcon {
                notif: root.notif
                showImage: false
            }
            Column {
                Layout.fillWidth: true
                spacing: Math.round(Theme.padding / 3)
                Text {
                    width: parent.width
                    text: root.notif.appName || I18n.tr("Notification")
                    elide: Text.ElideRight
                    font.family: Theme.font
                    font.pixelSize: Theme.fontSizeNormal
                    font.bold: true
                    color: root.notif.isCritical ? Theme.errorColor : Theme.textColor
                }
                Text {
                    width: parent.width
                    text: I18n.tr("Hidden while sharing your screen")
                    elide: Text.ElideRight
                    font.family: Theme.font
                    font.pixelSize: Theme.fontSizeSmall
                    color: Theme.subtextColor
                }
            }
            Icon {
                text: "visibility_off"
                size: Theme.fontSizeIconSmall
                color: Theme.subtextColor
            }
        }

        // Time left before the popup goes to the history
        Rectangle {
            visible: root.notif.timeout > 0
            anchors.left: parent.left
            anchors.bottom: parent.bottom
            width: parent.width * root.notif.timeLeft
            height: 2
            color: Qt.alpha(root.tint, 0.8)
        }
    }
}
