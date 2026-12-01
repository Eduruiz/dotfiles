// Ported from lyne-dots (https://github.com/caioax/lyne-dots, GPL-3.0), adapted for casquinha.
pragma ComponentBehavior: Bound
import QtQuick
import qs.services
import QtQuick.Layouts

// Header of a Quick Settings subpage: back, icon, title/subtitle and
// trailing controls (children are appended at the end). Without `showBack`
// it heads a popup of its own
RowLayout {
    id: root

    property string title: ""
    property string subtitle: ""
    property string icon: ""
    property color iconColor: Theme.accentColor
    property bool showBack: true

    readonly property int boxSize: Theme.fontSizeIconSmall * 2

    signal backClicked

    Layout.fillWidth: true
    spacing: Theme.spacing

    // casquinha: own back button (lyne's BackButton needs QtQuick.Controls).
    IconButton {
        visible: root.showBack
        icon: "arrow_back"
        size: root.boxSize
        onClicked: root.backClicked()
    }

    Rectangle {
        visible: root.icon !== ""
        implicitWidth: root.boxSize
        implicitHeight: root.boxSize
        radius: Theme.radiusLarge
        color: Qt.alpha(root.iconColor, 0.15)

        Behavior on color {
            enabled: !Theme.themeTransitioning
            ColorAnimation {
                duration: Theme.animDuration
            }
        }

        Text {
            anchors.centerIn: parent
            text: root.icon
            font.family: Theme.fontIcon
            font.pixelSize: Theme.fontSizeLarge
            color: root.iconColor
        }
    }

    ColumnLayout {
        Layout.fillWidth: true
        Layout.leftMargin: Theme.padding
        spacing: 0

        Text {
            Layout.fillWidth: true
            text: root.title
            font.family: Theme.font
            font.pixelSize: Theme.fontSizeLarge
            font.bold: true
            color: Theme.textColor
            elide: Text.ElideRight
        }

        Text {
            Layout.fillWidth: true
            visible: root.subtitle !== ""
            text: root.subtitle
            font.family: Theme.font
            font.pixelSize: Theme.fontSizeSmall
            color: Theme.subtextColor
            elide: Text.ElideRight
        }
    }
}
