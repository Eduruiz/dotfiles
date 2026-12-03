// CPU / RAM / temperature in the bar. Each value keeps the width of its
// usual widest text ("88%", "88°": a rare 100% still grows it), so the
// island doesn't jiggle as they change.

import QtQuick
import qs.services

Row {
    spacing: Theme.spacing + 4

    component Stat: Row {
        id: stat
        property string icon
        property string value
        property bool warn: false
        // Widest text it shows (digits are tabular, so any digit works)
        property string widest: "88%"
        spacing: 4
        Icon {
            anchors.verticalCenter: parent.verticalCenter
            text: parent.icon
            size: Theme.iconSize - 2
            color: parent.warn ? Theme.error : Theme.textMuted
        }
        Text {
            id: label
            anchors.verticalCenter: parent.verticalCenter
            width: Math.max(implicitWidth, widestMetrics.advanceWidth)
            horizontalAlignment: Text.AlignLeft
            text: parent.value
            color: parent.warn ? Theme.error : Theme.text
            font.family: Theme.fontText
            font.pixelSize: Theme.fontSize - 1
            font.features: {
                "tnum": 1
            }

            TextMetrics {
                id: widestMetrics
                text: stat.widest
                font: label.font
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
        widest: "88°"
        warn: SystemStats.tempC >= 85
        visible: SystemStats.tempC > 0
    }
}
