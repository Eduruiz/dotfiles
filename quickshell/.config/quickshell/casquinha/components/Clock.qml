// Clock: follows the system locale (LC_TIME) for time and date format.

import QtQuick
import Quickshell
import qs.services

Text {
    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }

    readonly property var loc: Qt.locale()

    text: loc.toString(clock.date, loc.timeFormat(Locale.ShortFormat)) + "  •  " + loc.toString(clock.date, "ddd") + ", " + loc.toString(clock.date, loc.dateFormat(Locale.ShortFormat))
    color: Theme.text
    font.family: Theme.fontText
    font.pixelSize: Theme.fontSize
    font.weight: Font.Medium
    font.features: {
        "tnum": 1
    }
}
