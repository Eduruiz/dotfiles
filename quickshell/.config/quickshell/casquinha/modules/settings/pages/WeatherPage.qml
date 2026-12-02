// Settings › Weather: where the forecast is for (bar, popup, login screen).

pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.services
import qs.components

ColumnLayout {
    id: root

    spacing: 24

    SettingsSection {
        title: "Weather"
        note: "Forecast from Open-Meteo (free, no account)"

        SettingsRow {
            title: "City"
            description: "Name as on a map; add the state or country if it's ambiguous (\"Springfield, Illinois\")"
            SettingsTextField {
                width: 320
                text: WeatherService.city
                placeholder: "City name"
                onCommitted: t => Settings.set("weather.city", t.trim())
            }
        }
        SettingsRow {
            title: "Guess from the IP"
            description: "When no city is set; asks ipwho.is, and it can pick a city far away"
            QsSwitch {
                checked: WeatherService.autoLocate
                onToggled: Settings.set("weather.autoLocate", checked)
            }
        }
        SettingsRow {
            title: "Now"
            description: WeatherService.error !== "" ? WeatherService.error : WeatherService.loading ? "Updating…" : WeatherService.available ? `${WeatherService.location}: ${Math.round(WeatherService.current.temp)}°, ${WeatherService.description(WeatherService.current.code)}` : "Not configured"
            ActionButton {
                icon: "refresh"
                text: "Refresh"
                baseColor: Theme.surfaceHigh
                onClicked: WeatherService.refresh(true)
            }
        }
    }
}
