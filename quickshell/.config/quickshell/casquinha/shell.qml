//@ pragma UseQApplication
//@ pragma Env QS_NO_RELOAD_POPUP=1
//@ pragma Env QT_QUICK_CONTROLS_STYLE=Basic

// casquinha — custom Quickshell shell.
// References: lyne-dots (github.com/caioax/lyne-dots, GPL-3) and end4/dots-hyprland (ii, GPL-3).

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import qs.services
import qs.modules.bar
import qs.modules.launcher
import qs.modules.notifications
import qs.modules.osd

ShellRoot {
    // Services that must exist from startup (QML singletons are created on
    // first access): IPC targets, the notification server, OSD watchers.
    Component.onCompleted: {
        void BrightnessService.available;
        void AudioService.volume;
        void OsdService.shown;
        void NotificationService.count;
    }

    Bar {}
    QuickLauncher {}
    AppDrawer {}
    NotificationOverlay {}
    OsdOverlay {}

    // qs -c casquinha ipc call media toggle
    IpcHandler {
        target: "media"
        function toggle(): void {
            MediaService.togglePopup(Hyprland.focusedMonitor?.name ?? "");
        }
    }

    // Hyprland global shortcut (no process spawn): hl.dsp.global("casquinha:launcher")
    GlobalShortcut {
        appid: "casquinha"
        name: "launcher"
        description: "Toggle quick launcher"
        // Bound with `release = true` in Hyprland: only `released` is delivered.
        onReleased: ShellState.toggleLauncher()
    }

    // qs -c casquinha ipc call launcher toggle   (quick launcher)
    // qs -c casquinha ipc call launcher drawer   (app drawer)
    IpcHandler {
        target: "launcher"
        function toggle(): void {
            ShellState.toggleLauncher();
        }
        function drawer(): void {
            ShellState.openDrawer("");
        }
        // Debug: names the quick launcher would show for a query.
        function search(text: string): string {
            return AppsService.quickQuery(text, 8).map(a => a.name).join(", ");
        }
    }

    // qs -c casquinha ipc call osd preview <style> <position>
    // styles: pill (top|bottom), card (center|bottom), vertical (right|left), attached (bar)
    IpcHandler {
        target: "osd"
        function preview(style: string, position: string): void {
            Settings.set("osd.style", style);
            Settings.set("osd.position", position);
            OsdService.show("volume");
        }
    }
}
