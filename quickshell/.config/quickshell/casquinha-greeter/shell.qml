//@ pragma Env QS_NO_RELOAD_POPUP=1

// casquinha-greeter — login screen for greetd, in casquinha's look.
//
// greetd runs a small Hyprland as the `greeter` user (system/greetd), which
// runs this config. The password field goes on one monitor (greeter.json's
// `monitor`); the others show only the wallpaper. Colors, wallpaper and
// weather location come from /var/lib/casquinha-greeter, written by
// casquinha's GreeterSync.
//
// Test in a normal session (no greetd): `qs -p ~/.config/quickshell/casquinha-greeter`.
// Any password logs "in" (the greeter just quits), "fail" fails; Esc quits.

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Greetd

ShellRoot {
    id: root

    readonly property string dataDir: Quickshell.env("CASQUINHA_GREETER_DIR") || "/var/lib/casquinha-greeter"
    readonly property bool testMode: !Greetd.available

    // greeter.json: { user, monitor, palette, weather: { lat, lon, name } }
    property var data: ({})
    readonly property var palette: data.palette ?? {}
    readonly property string user: data.user ?? ""
    readonly property string wallpaper: "file://" + dataDir + "/wallpaper"

    // The command greetd runs once the password is accepted (system/greetd/
    // session.sh). One path, no arguments: greetd joins the list with spaces
    // into a shell line, so arguments with spaces or redirections break
    readonly property var session: ["/etc/greetd/casquinha/session.sh"]

    // ---------------------------------------------------------------- login

    // idle | busy | failed | done
    property string status: "idle"
    property string message: ""
    property string _password: ""

    function login(password: string): void {
        if (status === "busy" || status === "done")
            return;
        message = "";
        if (user === "") {
            fail("No user configured");
            return;
        }
        status = "busy";
        _password = password;
        if (testMode) {
            fakeAuth.start();
            return;
        }
        if (Greetd.state !== GreetdState.Inactive)
            Greetd.cancelSession();
        Greetd.createSession(user);
    }

    function fail(text: string): void {
        _password = "";
        message = text;
        status = "failed";
    }

    Connections {
        target: Greetd
        enabled: !root.testMode

        function onAuthMessage(message, error, responseRequired, echoResponse) {
            if (responseRequired) {
                Greetd.respond(root._password);
                root._password = "";
            } else if (error) {
                root.message = message;
            }
        }
        function onAuthFailure(message) {
            root.fail(message || "Wrong password");
        }
        function onError(error) {
            root.fail(error);
        }
        function onReadyToLaunch() {
            root.status = "done";
            launchAfterFade.start();
        }
    }

    Timer {
        id: fakeAuth
        interval: 700
        onTriggered: {
            if (root._password === "fail") {
                root.fail("Wrong password");
                return;
            }
            root.status = "done";
            launchAfterFade.start();
        }
    }

    // The screens fade to black (GreeterWindow) before the session starts, so
    // the switch reads as one transition: greeter, black, session
    Timer {
        id: launchAfterFade
        interval: 450
        onTriggered: {
            if (root.testMode)
                Qt.quit();
            else
                Greetd.launch(root.session);
        }
    }

    // ---------------------------------------------------------------- data

    FileView {
        path: root.dataDir + "/greeter.json"
        onLoaded: {
            try {
                root.data = JSON.parse(text());
            } catch (e) {
                console.warn("[greeter] invalid greeter.json", e);
            }
        }
        onLoadFailed: console.warn("[greeter] no", path, "- using defaults")
    }

    // Weather: one request at startup, then every 15 minutes
    property var weather: null // { temp, code, isDay }
    readonly property var weatherPlace: data.weather ?? null

    onWeatherPlaceChanged: fetchWeather()

    function fetchWeather(): void {
        if (!weatherPlace || weatherProc.running)
            return;
        weatherProc.command = ["curl", "-s", "--max-time", "15", "https://api.open-meteo.com/v1/forecast?latitude=" + weatherPlace.lat + "&longitude=" + weatherPlace.lon + "&current=temperature_2m,weather_code,is_day"];
        weatherProc.running = true;
    }

    Process {
        id: weatherProc
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const cur = JSON.parse(text).current;
                    root.weather = {
                        temp: Math.round(cur.temperature_2m),
                        code: cur.weather_code,
                        isDay: cur.is_day === 1
                    };
                } catch (e) {
                    // Network not up yet: the timer tries again
                }
            }
        }
    }

    Timer {
        interval: root.weather ? 15 * 60 * 1000 : 20 * 1000
        running: root.weatherPlace !== null
        repeat: true
        onTriggered: root.fetchWeather()
    }

    // ---------------------------------------------------------------- power

    function power(action: string): void {
        Quickshell.execDetached(["systemctl", action]);
    }

    // ---------------------------------------------------------------- screens

    // The screen with the password field: the configured one, else the first
    readonly property var primaryScreen: Quickshell.screens.find(s => s.name === (data.monitor ?? "")) ?? Quickshell.screens[0]

    Variants {
        model: Quickshell.screens

        GreeterWindow {
            required property var modelData
            screen: modelData
            greeter: root
            primary: modelData === root.primaryScreen
        }
    }
}
