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
        clipboardOpen = false;
        launcherMode = launcherMode === "" ? "quick" : "";
    }

    function openDrawer(text) {
        handoffText = text ?? "";
        launcherMode = "drawer";
    }

    // Clipboard history panel (Super+V).
    property bool clipboardOpen: false

    function toggleClipboard() {
        clipboardOpen = !clipboardOpen;
        if (clipboardOpen)
            launcherMode = "";
    }

    // Monitor where the quick settings popup is open ("" = closed).
    property string quickSettingsScreen: ""

    // Page the quick settings opens on ("home", "bluetooth", "wifi", "sound").
    property string quickSettingsPage: "home"

    function openQuickSettings(screenName, page) {
        quickSettingsPage = page || "home";
        quickSettingsScreen = screenName;
    }

    function toggleQuickSettings(screenName) {
        quickSettingsPage = "home";
        quickSettingsScreen = quickSettingsScreen === screenName ? "" : screenName;
    }

    function closeLauncher() {
        launcherMode = "";
    }
}
