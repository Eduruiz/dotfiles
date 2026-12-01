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

ShellRoot {
    Bar {}

    // qs -c casquinha ipc call media toggle
    IpcHandler {
        target: "media"
        function toggle(): void {
            MediaService.togglePopup(Hyprland.focusedMonitor?.name ?? "");
        }
    }
}
