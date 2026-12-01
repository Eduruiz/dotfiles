pragma Singleton

// Global UI state shared between modules (open panels, etc.).

import QtQuick
import Quickshell

Singleton {
    // "" (closed) | "quick" (Super launcher) | "drawer" (categorized app drawer)
    property string launcherMode: ""
    // Search text handed from the quick launcher to the drawer.
    property string handoffText: ""

    function toggleLauncher() {
        launcherMode = launcherMode === "" ? "quick" : "";
    }

    function openDrawer(text) {
        handoffText = text ?? "";
        launcherMode = "drawer";
    }

    function closeLauncher() {
        launcherMode = "";
    }
}
