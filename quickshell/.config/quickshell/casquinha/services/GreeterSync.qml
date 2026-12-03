pragma Singleton
pragma ComponentBehavior: Bound

// Keeps the login screen (casquinha-greeter, run by greetd as the `greeter`
// user) in step with the shell. The greeter can't read this home, so the
// palette, the wallpaper and the weather location are copied to a shared
// directory it can read:
//
//   /var/lib/casquinha-greeter/greeter.json   { user, monitor, palette, weather }
//   /var/lib/casquinha-greeter/wallpaper      copy of the current wallpaper
//                                             (a video's poster)
//
// The directory is created (owned by this user) by system/greetd/install.sh;
// when it's missing or not writable nothing is written.
//
// Settings: greeter.sync (default true), greeter.monitor (output that gets
// the password field; "" = the first one), greeter.wallpaper (image for the
// login screen; "" = the desktop's)

import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    readonly property string dir: "/var/lib/casquinha-greeter"
    readonly property bool enabled: Settings.get("greeter.sync", true)
    readonly property string monitor: Settings.get("greeter.monitor", "")

    readonly property var data: ({
            user: Quickshell.env("USER"),
            monitor: root.monitor,
            fill: WallpaperService.fill,
            palette: ThemeService.palette,
            weather: WeatherService._coords ? {
                lat: WeatherService._coords.lat,
                lon: WeatherService._coords.lon,
                name: WeatherService._coords.name
            } : null
        })

    // Coalesces the bursts of changes at startup and on theme switches
    onDataChanged: schedule()
    readonly property string wallpaper: Settings.get("greeter.wallpaper", "") || ThemeService.wallpaper
    onWallpaperChanged: schedule()

    function schedule(): void {
        if (Settings.loaded && ThemeService.ready)
            writeTimer.restart();
    }

    Timer {
        id: writeTimer
        interval: 2000
        onTriggered: root.write()
    }

    function write(): void {
        if (!root.enabled || writer.running)
            return;
        writer.command = ["sh", "-c", root.script, "sh", root.dir, JSON.stringify(root.data, null, 2) + "\n", root.wallpaper, WallpaperService.isVideo(root.wallpaper) ? WallpaperService.posterScript : ""];
        writer.running = true;
    }

    // Writes through a temp file + rename so the greeter never reads half a
    // file; the wallpaper is copied only when it changed. $4: the poster
    // script, for a video
    readonly property string script: 'd=$1
[ -d "$d" ] && [ -w "$d" ] || exit 0
printf %s "$2" > "$d/greeter.json.tmp" && mv -f "$d/greeter.json.tmp" "$d/greeter.json"
w=$3
[ -n "$4" ] && w=$("$4" "$3")
if [ -f "$w" ] && ! cmp -s "$w" "$d/wallpaper"; then
    cp -f "$w" "$d/wallpaper.tmp" && mv -f "$d/wallpaper.tmp" "$d/wallpaper"
fi'

    Process {
        id: writer
        stderr: StdioCollector {
            onStreamFinished: if (text.trim() !== "")
                console.warn("[GreeterSync]", text.trim())
        }
    }
}
