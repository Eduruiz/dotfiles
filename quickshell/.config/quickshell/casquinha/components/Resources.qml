// CPU / RAM / temperature in the bar.

import QtQuick
import qs.services

Row {
    spacing: Theme.spacing + 4

    component Stat: Row {
        property string icon
        property string value
        property bool warn: false
        spacing: 4
        Icon {
            anchors.verticalCenter: parent.verticalCenter
            text: parent.icon
            size: Theme.iconSize - 2
            color: parent.warn ? Theme.error : Theme.textMuted
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: parent.value
            color: parent.warn ? Theme.error : Theme.text
            font.family: Theme.fontText
            font.pixelSize: Theme.fontSize - 1
            font.features: {
                "tnum": 1
            }
        }
    }

    Stat {
        icon: "memory"
        value: Math.round(SystemStats.cpu * 100) + "%"
        warn: SystemStats.cpu > 0.9
    }
    Stat {
        icon: "memory_alt"
        value: Math.round(SystemStats.memory * 100) + "%"
        warn: SystemStats.memory > 0.9
    }
    Stat {
        icon: "thermostat"
        value: Math.round(SystemStats.tempC) + "°"
        warn: SystemStats.tempC >= 85
        visible: SystemStats.tempC > 0
    }
}
