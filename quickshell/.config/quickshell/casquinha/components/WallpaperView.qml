// One wallpaper, an image or a video (WallpaperService.isVideo), fitted by
// WallpaperService.fill. A video shows its poster until its first frame,
// then plays muted, in a loop, while `playing`.
//
// Views of the same video keep to one clock: when one starts, or resumes
// with `catchUp`, it seeks to (now % length), so the lock screen and the
// desktop under it show the same moment. A resume in sight (a fullscreen
// window gone) goes on from its own frame instead: the seek would show a
// jump.

import QtQuick
import QtMultimedia
import qs.services

Item {
    id: root

    // Absolute path; "" shows nothing
    property string path: ""
    property bool playing: true
    // A resume seeks to the shared clock (set while the view is hidden)
    property bool catchUp: true
    // Use Qt's image cache (the lock screen: a preloaded copy shows at once)
    property bool cached: false
    // The still (image or poster) is loaded: safe to show
    readonly property bool ready: still.status === Image.Ready
    readonly property bool video: WallpaperService.isVideo(path)

    Image {
        id: still
        anchors.fill: parent
        // Waits for a size: a load at 0x0 would decode the full image first
        source: root.path && root.width > 0 && root.height > 0 ? "file://" + WallpaperService.still(root.path) : ""
        fillMode: WallpaperService.fillMode(WallpaperService.fill)
        asynchronous: true
        cache: root.cached
        // Keeps the picture while a fit change reloads it
        retainWhileLoading: true
        // "center" shows the image at its own size
        sourceSize: WallpaperService.fill === "center" ? undefined : Qt.size(root.width, root.height)
    }

    Loader {
        anchors.fill: parent
        active: root.video
        sourceComponent: Video {
            id: player
            source: "file://" + root.path
            muted: true
            loops: MediaPlayer.Infinite
            // VideoOutput has no "center": a video is cropped then
            fillMode: ({
                    contain: VideoOutput.PreserveAspectFit,
                    stretch: VideoOutput.Stretch
                })[WallpaperService.fill] ?? VideoOutput.PreserveAspectCrop
            // Over the poster once a frame is up (no black flash)
            opacity: shown ? 1 : 0
            property bool shown: false

            readonly property bool wanted: root.playing && root.visible

            function sync(): void {
                if (duration > 0)
                    seek(Date.now() % duration);
            }
            property bool started: false

            function apply(): void {
                if (wanted) {
                    if (!started || root.catchUp)
                        sync();
                    started = true;
                    play();
                } else {
                    pause();
                }
            }

            onWantedChanged: apply()
            onDurationChanged: if (wanted)
                sync()
            Component.onCompleted: apply()
            onPositionChanged: if (!shown && position > 0)
                shown = true
        }
    }
}
