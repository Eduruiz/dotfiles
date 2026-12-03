// Quick settings tile: icon + title + subtitle. Clicking the body toggles;
// the chevron (when `hasPage`) opens the detail page.

import QtQuick
import QtQuick.Layouts
import qs.services
import qs.components

Rectangle {
    id: root

    property string icon
    property string title
    property string subtitle: ""
    property bool active: false
    property bool hasPage: false
    property bool enabled: true
    signal toggled
    signal pageRequested

    Layout.fillWidth: true
    implicitHeight: 64
    radius: 20
    opacity: enabled ? 1 : 0.45
    color: active ? Theme.primary : body.containsMouse ? Theme.surfaceHigh : Theme.surface
    Behavior on color {
        ColorAnimation {
            duration: 150
        }
    }

    readonly property color fg: active ? Theme.textOnPrimary : Theme.text

    // Keyboard: Space toggles, Enter opens the page (toggles when there's none)
    activeFocusOnTab: enabled
    Keys.onSpacePressed: root.toggled()
    Keys.onReturnPressed: root.hasPage ? root.pageRequested() : root.toggled()
    Keys.onEnterPressed: root.hasPage ? root.pageRequested() : root.toggled()
    FocusRing {}

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: 14
        anchors.rightMargin: 6
        spacing: 12

        Icon {
            text: root.icon
            size: 24
            filled: root.active
            color: root.fg
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 0
            Text {
                Layout.fillWidth: true
                text: root.title
                elide: Text.ElideRight
                color: root.fg
                font.family: Theme.fontText
                font.pixelSize: Theme.fontSize - 1
                font.weight: Font.DemiBold
            }
            Text {
                Layout.fillWidth: true
                visible: text !== ""
                text: root.subtitle
                elide: Text.ElideRight
                color: Qt.alpha(root.fg, 0.75)
                font.family: Theme.fontText
                font.pixelSize: Theme.fontSize - 3
            }
        }

        // Chevron → detail page
        Rectangle {
            visible: root.hasPage
            Layout.preferredWidth: 36
            Layout.preferredHeight: 52
            radius: 16
            color: chevron.containsMouse ? Qt.alpha(root.fg, 0.12) : "transparent"
            Icon {
                anchors.centerIn: parent
                text: "chevron_right"
                size: 22
                color: root.fg
            }
            MouseArea {
                id: chevron
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: root.pageRequested()
            }
        }
    }

    MouseArea {
        id: body
        anchors.fill: parent
        anchors.rightMargin: root.hasPage ? 44 : 0
        hoverEnabled: true
        enabled: root.enabled
        cursorShape: Qt.PointingHandCursor
        onClicked: root.toggled()
    }
}
