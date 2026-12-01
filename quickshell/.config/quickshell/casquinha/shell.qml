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

ShellRoot {
    Bar {}
    QuickLauncher {}
    AppDrawer {}
    NotificationOverlay {}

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
}
