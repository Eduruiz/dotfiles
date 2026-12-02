pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import qs.services
import qs.components

// Ported from lyne-dots' WeatherTab (https://github.com/caioax/lyne-dots, GPL-3.0),
// adapted for casquinha (Material Symbols icons, Theme tokens).
//
// Weather now, the next 24 hours (every 2 hours, over a temperature curve)
// and the week, each day's range drawn against the whole week's
ColumnLayout {
    id: root

    // Shown to the user (the dashboard is open on this tab)
    property bool active: false

    readonly property var current: WeatherService.current
    readonly property var today: WeatherService.daily[0] ?? null
    // One every 2 hours
    readonly property var hours: WeatherService.hourly.filter((h, i) => i % 2 === 0)
    readonly property real weekMin: Math.min(...WeatherService.daily.map(d => d.min))
    readonly property real weekMax: Math.max(...WeatherService.daily.map(d => d.max))

    onActiveChanged: {
        if (active)
            WeatherService.refresh(false);
    }

    spacing: Theme.spacing

    function uvLabel(uv: int): string {
        if (uv >= 11)
            return I18n.tr("Extreme");
        if (uv >= 8)
            return I18n.tr("Very high");
        if (uv >= 6)
            return I18n.tr("High");
        if (uv >= 3)
            return I18n.tr("Moderate");
        return I18n.tr("Low");
    }

    function uvColor(uv: int): color {
        if (uv >= 8)
            return Theme.errorColor;
        if (uv >= 6)
            return Theme.warningColor;
        return Theme.successColor;
    }

    // ==================== EMPTY / ERROR ====================
    Card {
        visible: !WeatherService.available
        Layout.fillWidth: true
        Layout.preferredHeight: Theme.fontSizeIconLarge * 8

        Item {
            Layout.fillHeight: true
        }

        Spinner {
            Layout.alignment: Qt.AlignHCenter
            running: WeatherService.loading
            visible: running
            color: Theme.subtextColor
        }

        Text {
            Layout.alignment: Qt.AlignHCenter
            visible: !WeatherService.loading
            text: (WeatherService.error || I18n.tr("Weather unavailable"))
            font.family: Theme.font
            font.pixelSize: Theme.fontSizeSmall
            color: Theme.subtextColor
        }

        RefreshButton {
            Layout.alignment: Qt.AlignHCenter
            visible: !WeatherService.loading
            size: Theme.fontSizeSmall * 2
            loading: WeatherService.loading
            onClicked: WeatherService.refresh(true)
        }

        Item {
            Layout.fillHeight: true
        }
    }

    // ==================== NOW ====================
    Card {
        visible: WeatherService.available
        Layout.fillWidth: true

        CardHeader {
            icon: "location_on"
            title: WeatherService.location
            subtitle: WeatherService.lastUpdate > 0 ? I18n.tr("Updated %1", new Date(WeatherService.lastUpdate).toLocaleTimeString(I18n.locale, "hh:mm")) : ""

            RefreshButton {
                size: Theme.fontSizeSmall * 2
                loading: WeatherService.loading
                onClicked: WeatherService.refresh(true)
            }
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.spacing * 2

            // Conditions
            RowLayout {
                Layout.alignment: Qt.AlignVCenter
                spacing: Theme.spacing * 2

                Icon {
                    text: root.current ? WeatherService.icon(root.current.code, root.current.isDay) : ""
                    size: Theme.fontSizeIconLarge * 2.2
                    filled: true
                    color: Theme.accentColor
                }

                ColumnLayout {
                    spacing: 0

                    Text {
                        text: (root.current?.temp ?? 0) + "°"
                        font.family: Theme.font
                        font.pixelSize: Theme.fontSizeIconLarge * 1.5
                        font.bold: true
                        color: Theme.textColor
                    }

                    Text {
                        text: root.current ? WeatherService.description(root.current.code) : ""
                        font.family: Theme.font
                        font.pixelSize: Theme.fontSizeNormal
                        color: Theme.textColor
                    }

                    Text {
                        text: I18n.tr("Feels %1°", root.current?.feelsLike ?? 0)
                        font.family: Theme.font
                        font.pixelSize: Theme.fontSizeSmall
                        color: Theme.subtextColor
                    }

                    Text {
                        text: "↑ " + (root.today?.max ?? 0) + "°  ↓ " + (root.today?.min ?? 0) + "°"
                        font.family: Theme.font
                        font.pixelSize: Theme.fontSizeSmall
                        color: Theme.subtextColor
                    }
                }
            }

            // Details
            GridLayout {
                Layout.fillWidth: true
                columns: 3
                uniformCellWidths: true
                rowSpacing: Theme.padding
                columnSpacing: Theme.padding

                DetailTile {
                    icon: "humidity_percentage"
                    label: I18n.tr("Humidity")
                    value: (root.current?.humidity ?? 0) + "%"
                }

                DetailTile {
                    icon: "air"
                    label: I18n.tr("Wind")
                    value: (root.current?.wind ?? 0) + " km/h"
                }

                DetailTile {
                    icon: "water_drop"
                    label: I18n.tr("Rain")
                    value: (root.today?.rain ?? 0) + "%"
                }

                DetailTile {
                    icon: "wb_sunny"
                    label: "UV"
                    value: (root.current?.uv ?? 0) + " " + root.uvLabel(root.current?.uv ?? 0)
                    accent: root.uvColor(root.current?.uv ?? 0)
                }

                DetailTile {
                    icon: "wb_twilight"
                    label: I18n.tr("Sunrise")
                    value: WeatherService.sunrise
                    accent: Theme.warningColor
                }

                DetailTile {
                    icon: "bedtime"
                    label: I18n.tr("Sunset")
                    value: WeatherService.sunset
                    accent: Theme.warningColor
                }
            }
        }
    }

    // ==================== NEXT 24 HOURS ====================
    Card {
        visible: WeatherService.available && root.hours.length > 0
        Layout.fillWidth: true

        CardHeader {
            icon: "schedule"
            title: I18n.tr("Next 24 hours")
        }

        Item {
            id: hoursArea

            readonly property real columnWidth: width / Math.max(1, root.hours.length)
            readonly property real labelHeight: Theme.fontSizeSmall + Theme.padding
            readonly property real iconHeight: Theme.fontSizeIcon + Theme.padding
            // The curve lives between the icons and the rain bars
            readonly property real curveTop: labelHeight + iconHeight + labelHeight
            readonly property real curveHeight: Theme.fontSizeIconLarge * 1.5
            // Rain chance bars under the curve, their value below when likely
            readonly property real rainTop: curveTop + curveHeight + Theme.padding * 2
            readonly property real rainHeight: Theme.fontSizeIcon
            readonly property int rainShown: 20
            readonly property real minTemp: Math.min(...root.hours.map(h => h.temp))
            readonly property real maxTemp: Math.max(...root.hours.map(h => h.temp))

            function pointY(temp: real): real {
                const span = Math.max(1, maxTemp - minTemp);
                return curveTop + curveHeight * (1 - (temp - minTemp) / span);
            }

            Layout.fillWidth: true
            implicitHeight: rainTop + rainHeight + labelHeight

            Canvas {
                id: curve
                anchors.fill: parent

                // Canvas colors aren't bindings: repaint when the theme changes
                readonly property color lineColor: Theme.accentColor

                onWidthChanged: requestPaint()
                onLineColorChanged: requestPaint()
                Connections {
                    target: WeatherService
                    function onHourlyChanged() {
                        curve.requestPaint();
                    }
                }

                onPaint: {
                    const ctx = getContext("2d");
                    ctx.reset();
                    const pts = root.hours.map((h, i) => [hoursArea.columnWidth * (i + 0.5), hoursArea.pointY(h.temp)]);
                    if (pts.length < 2)
                        return;

                    // Soft fill under a smooth line
                    const path = () => {
                        ctx.moveTo(pts[0][0], pts[0][1]);
                        for (let i = 1; i < pts.length; i++) {
                            const mx = (pts[i - 1][0] + pts[i][0]) / 2;
                            ctx.bezierCurveTo(mx, pts[i - 1][1], mx, pts[i][1], pts[i][0], pts[i][1]);
                        }
                    };
                    const bottom = hoursArea.curveTop + hoursArea.curveHeight;
                    ctx.beginPath();
                    path();
                    ctx.lineTo(pts[pts.length - 1][0], bottom);
                    ctx.lineTo(pts[0][0], bottom);
                    ctx.closePath();
                    const grad = ctx.createLinearGradient(0, hoursArea.curveTop, 0, bottom);
                    grad.addColorStop(0, Qt.alpha(lineColor, 0.4));
                    grad.addColorStop(1, Qt.alpha(lineColor, 0));
                    ctx.fillStyle = grad;
                    ctx.fill();

                    ctx.beginPath();
                    path();
                    ctx.strokeStyle = lineColor;
                    ctx.lineWidth = 2;
                    ctx.stroke();

                    ctx.fillStyle = lineColor;
                    for (const p of pts) {
                        ctx.beginPath();
                        ctx.arc(p[0], p[1], 3, 0, Math.PI * 2);
                        ctx.fill();
                    }
                }
            }

            Repeater {
                model: root.hours

                Item {
                    id: hour

                    required property var modelData
                    required property int index

                    x: hoursArea.columnWidth * index
                    width: hoursArea.columnWidth
                    height: hoursArea.height

                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: hour.index === 0 ? I18n.tr("Now") : hour.modelData.date.toLocaleTimeString(I18n.locale, I18n.locale.timeFormat(Locale.ShortFormat).includes("AP") ? "h AP" : "HH")
                        font.family: Theme.font
                        font.pixelSize: Theme.fontSizeSmall
                        font.bold: hour.index === 0
                        color: hour.index === 0 ? Theme.textColor : Theme.subtextColor
                    }

                    Icon {
                        y: hoursArea.labelHeight
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: WeatherService.icon(hour.modelData.code, hour.modelData.isDay)
                        size: Theme.fontSizeIcon
                        color: Theme.textColor
                    }

                    // Temperature just above its point
                    Text {
                        y: hoursArea.pointY(hour.modelData.temp) - height - Theme.padding / 2
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: hour.modelData.temp + "°"
                        font.family: Theme.font
                        font.pixelSize: Theme.fontSizeSmall
                        font.bold: true
                        color: Theme.textColor
                    }

                    // Rain chance: a bar on a faint track
                    Rectangle {
                        y: hoursArea.rainTop
                        anchors.horizontalCenter: parent.horizontalCenter
                        width: Theme.padding
                        height: hoursArea.rainHeight
                        radius: width / 2
                        color: Qt.alpha(Theme.surface3Color, 0.35)

                        Rectangle {
                            anchors.bottom: parent.bottom
                            width: parent.width
                            height: hour.modelData.rain > 0 ? Math.max(width, parent.height * hour.modelData.rain / 100) : 0
                            radius: width / 2
                            color: Qt.alpha(Theme.accentColor, hour.modelData.rain >= hoursArea.rainShown ? 1 : 0.5)
                        }
                    }

                    Text {
                        anchors.bottom: parent.bottom
                        anchors.horizontalCenter: parent.horizontalCenter
                        visible: hour.modelData.rain >= hoursArea.rainShown
                        text: hour.modelData.rain + "%"
                        font.family: Theme.font
                        font.pixelSize: Theme.fontSizeSmall - 2
                        font.bold: true
                        color: Theme.accentColor
                    }
                }
            }
        }
    }

    // ==================== WEEK ====================
    Card {
        visible: WeatherService.available && WeatherService.daily.length > 0
        Layout.fillWidth: true
        spacing: Theme.padding

        CardHeader {
            icon: "calendar_month"
            title: I18n.trn("%n day", "%n days", WeatherService.daily.length)
        }

        Repeater {
            model: WeatherService.daily

            RowLayout {
                id: day

                required property var modelData
                required property int index

                Layout.fillWidth: true
                spacing: Theme.spacing

                Text {
                    Layout.preferredWidth: Theme.fontSizeNormal * 4
                    text: day.index === 0 ? I18n.tr("Today") : I18n.capitalize(day.modelData.date.toLocaleDateString(I18n.locale, "ddd"))
                    font.family: Theme.font
                    font.pixelSize: Theme.fontSizeNormal
                    font.bold: day.index === 0
                    color: day.index === 0 ? Theme.textColor : Theme.subtextColor
                }

                Icon {
                    Layout.preferredWidth: Theme.fontSizeIcon * 1.5
                    text: WeatherService.icon(day.modelData.code, true)
                    size: Theme.fontSizeIconSmall + 2
                    color: Theme.textColor
                }

                Row {
                    Layout.preferredWidth: Theme.fontSizeSmall * 4.5
                    spacing: 2
                    opacity: day.modelData.rain >= 20 ? 1 : 0.35
                    Icon {
                        anchors.verticalCenter: parent.verticalCenter
                        text: "water_drop"
                        filled: true
                        size: Theme.fontSizeSmall
                        color: day.modelData.rain >= 20 ? Theme.accentColor : Theme.subtextColor
                    }
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: day.modelData.rain + "%"
                        font.family: Theme.font
                        font.pixelSize: Theme.fontSizeSmall
                        color: day.modelData.rain >= 20 ? Theme.accentColor : Theme.subtextColor
                    }
                }

                Text {
                    Layout.preferredWidth: Theme.fontSizeSmall * 2.5
                    text: day.modelData.min + "°"
                    font.family: Theme.font
                    font.pixelSize: Theme.fontSizeSmall
                    color: Theme.subtextColor
                    horizontalAlignment: Text.AlignRight
                }

                // Day's range against the week's
                Item {
                    Layout.fillWidth: true
                    implicitHeight: Theme.padding

                    readonly property real span: Math.max(1, root.weekMax - root.weekMin)

                    Rectangle {
                        anchors.fill: parent
                        radius: height / 2
                        color: Qt.alpha(Theme.surface3Color, 0.5)
                    }

                    Rectangle {
                        x: parent.width * (day.modelData.min - root.weekMin) / parent.span
                        width: Math.max(height, parent.width * (day.modelData.max - day.modelData.min) / parent.span)
                        height: parent.height
                        radius: height / 2
                        gradient: Gradient {
                            orientation: Gradient.Horizontal
                            GradientStop {
                                position: 0
                                color: Theme.accentColor
                            }
                            GradientStop {
                                position: 1
                                color: Theme.warningColor
                            }
                        }
                    }

                    // Now, on today's bar
                    Rectangle {
                        visible: day.index === 0 && root.current !== null
                        readonly property real ratio: ((root.current?.temp ?? 0) - root.weekMin) / parent.span
                        x: parent.width * Math.max(0, Math.min(1, ratio)) - width / 2
                        anchors.verticalCenter: parent.verticalCenter
                        width: parent.height * 2
                        height: width
                        radius: width / 2
                        color: Theme.textColor
                        border.width: 2
                        border.color: Theme.accentColor
                    }
                }

                Text {
                    Layout.preferredWidth: Theme.fontSizeSmall * 2.5
                    text: day.modelData.max + "°"
                    font.family: Theme.font
                    font.pixelSize: Theme.fontSizeSmall
                    font.bold: true
                    color: Theme.textColor
                }

                // UV, its level shown by the color only
                Row {
                    Layout.preferredWidth: Theme.fontSizeSmall * 3
                    layoutDirection: Qt.RightToLeft
                    spacing: 2
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: day.modelData.uv
                        font.family: Theme.font
                        font.pixelSize: Theme.fontSizeSmall
                        color: root.uvColor(day.modelData.uv)
                    }
                    Icon {
                        anchors.verticalCenter: parent.verticalCenter
                        text: "wb_sunny"
                        filled: true
                        size: Theme.fontSizeSmall
                        color: root.uvColor(day.modelData.uv)
                    }
                }
            }
        }
    }
}
