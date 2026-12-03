// Thumbnails of WallpaperService.images (a video's poster, with a badge);
// the selected one has a check.
// Keyboard: arrows/hjkl move in the grid, Enter/Space pick. The folder is
// read again each time the picker shows.

pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell.Widgets
import qs.services
import qs.components

GridLayout {
    id: root

    property string selected: ""
    signal picked(string path)

    Layout.fillWidth: true
    columns: 4

    // The folder is read again whenever the picker shows (files added since)
    Component.onCompleted: WallpaperService.refresh()
    onVisibleChanged: if (visible)
        WallpaperService.refresh()
    columnSpacing: 10
    rowSpacing: 10

    Repeater {
        id: tiles
        model: WallpaperService.images

        Rectangle {
            id: tile
            required property string modelData
            required property int index
            readonly property bool current: modelData === root.selected

            Layout.fillWidth: true
            Layout.preferredHeight: width * 9 / 16
            radius: 12
            color: Theme.surfaceHigh
            border.width: current ? 3 : 0
            border.color: Theme.primary

            // Rounded thumbnail (inside the selection border)
            ClippingRectangle {
                anchors.fill: parent
                anchors.margins: tile.current ? 5 : 0
                radius: tile.current ? tile.radius - 4 : tile.radius
                color: "transparent"

                Image {
                    anchors.fill: parent
                    source: "file://" + WallpaperService.still(tile.modelData)
                    sourceSize: Qt.size(320, 180)
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                    opacity: status === Image.Ready ? 1 : 0
                    Behavior on opacity {
                        NumberAnimation {
                            duration: 200
                        }
                    }
                }
            }

            // Name on hover/focus
            Rectangle {
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                anchors.margins: 6
                height: 22
                radius: 8
                color: Qt.alpha(Theme.background, 0.8)
                opacity: hover.hovered || tile.activeFocus ? 1 : 0
                Behavior on opacity {
                    NumberAnimation {
                        duration: 120
                    }
                }
                Text {
                    anchors.fill: parent
                    anchors.leftMargin: 8
                    anchors.rightMargin: 8
                    verticalAlignment: Text.AlignVCenter
                    text: tile.modelData.split("/").pop()
                    elide: Text.ElideMiddle
                    color: Theme.text
                    font.family: Theme.fontText
                    font.pixelSize: Theme.fontSize - 4
                }
            }

            // Video badge
            Rectangle {
                visible: WallpaperService.isVideo(tile.modelData)
                anchors.top: parent.top
                anchors.left: parent.left
                anchors.margins: 8
                width: 24
                height: 24
                radius: 12
                color: Qt.alpha(Theme.background, 0.8)
                Icon {
                    anchors.centerIn: parent
                    text: "play_arrow"
                    size: 16
                    color: Theme.text
                }
            }

            Rectangle {
                visible: tile.current
                anchors.top: parent.top
                anchors.right: parent.right
                anchors.margins: 8
                width: 24
                height: 24
                radius: 12
                color: Theme.primary
                Icon {
                    anchors.centerIn: parent
                    text: "check"
                    size: 16
                    color: Theme.textOnPrimary
                }
            }

            HoverHandler {
                id: hover
                cursorShape: Qt.PointingHandCursor
            }
            TapHandler {
                onTapped: root.picked(tile.modelData)
            }

            activeFocusOnTab: true
            FocusRing {}

            Keys.onPressed: event => {
                const k = event.key;
                const step = (k === Qt.Key_Left || k === Qt.Key_H) ? -1 : (k === Qt.Key_Right || k === Qt.Key_L) ? 1 : (k === Qt.Key_Up || k === Qt.Key_K) ? -root.columns : (k === Qt.Key_Down || k === Qt.Key_J) ? root.columns : 0;
                if (k === Qt.Key_Return || k === Qt.Key_Enter || k === Qt.Key_Space) {
                    root.picked(tile.modelData);
                    event.accepted = true;
                    return;
                }
                if (step === 0)
                    return;
                const target = tile.index + step;
                // Off the grid (up from the first row, down from the last):
                // let the page move to the controls around it
                if (target < 0 || target >= tiles.count)
                    return;
                tiles.itemAt(target).forceActiveFocus();
                event.accepted = true;
            }
        }
    }
}
