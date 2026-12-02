// Bar: current weather icon + temperature; click toggles the forecast popup.
// Hidden until there is data (or when weather is not configured).

import QtQuick
import qs.services

MouseArea {
    id: root

    signal toggled

    visible: WeatherService.available
    implicitWidth: row.implicitWidth
    implicitHeight: row.implicitHeight
    cursorShape: Qt.PointingHandCursor
    onClicked: root.toggled()

    Row {
        id: row
        spacing: 4

        Icon {
            anchors.verticalCenter: parent.verticalCenter
            text: WeatherService.available ? WeatherService.icon(WeatherService.current.code, WeatherService.current.isDay) : ""
            filled: true
            size: Theme.iconSize
            color: Theme.warningColor
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: WeatherService.available ? WeatherService.current.temp + "°" : ""
            color: Theme.text
            font.family: Theme.fontText
            font.pixelSize: Theme.fontSize
            font.weight: Font.Medium
            font.features: {
                "tnum": 1
            }
        }
    }
}
