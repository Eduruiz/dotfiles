pragma Singleton

// Global UI state shared between modules (open panels, etc.).

import QtQuick
import Quickshell
import Quickshell.Hyprland

Singleton {
    // Monitor an overlay opens on: the focused one, captured when it opens.
    // Overlays have one window per monitor and only that one shows (moving a
    // mapped window to another screen crashes this Quickshell/Qt build).
    property string launcherScreen: ""
    property string clipboardScreen: ""

    function focusedScreen() {
        return Hyprland.focusedMonitor?.name ?? "";
    }

    // "" (closed) | "quick" (Super launcher) | "drawer" (categorized app drawer)
    property string launcherMode: ""
    // Search text handed from the quick launcher to the drawer.
    property string handoffText: ""

    // Text the quick launcher opens with (e.g. "." for the emoji mode).
    property string launcherPrefill: ""

    function openLauncherWith(text) {
        clipboardOpen = false;
        launcherPrefill = text ?? "";
        if (launcherMode === "")
            launcherScreen = focusedScreen();
        launcherMode = "quick";
    }

    function toggleLauncher() {
        launcherPrefill = "";
        clipboardOpen = false;
        if (launcherMode === "")
            launcherScreen = focusedScreen();
        launcherMode = launcherMode === "" ? "quick" : "";
    }

    function openDrawer(text) {
        handoffText = text ?? "";
        if (launcherMode === "")
            launcherScreen = focusedScreen();
        launcherMode = "drawer";
    }

    // Clipboard history panel (Super+V).
    property bool clipboardOpen: false

    function toggleClipboard() {
        if (!clipboardOpen)
            clipboardScreen = focusedScreen();
        clipboardOpen = !clipboardOpen;
        if (clipboardOpen)
            launcherMode = "";
    }

    // Keybinds panel (Super+/): the described Hyprland binds
    property bool keybindsOpen: false
    property string keybindsScreen: ""

    function toggleKeybinds() {
        if (!keybindsOpen)
            keybindsScreen = focusedScreen();
        keybindsOpen = !keybindsOpen;
        if (keybindsOpen) {
            launcherMode = "";
            clipboardOpen = false;
        }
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

    // Settings window (Super+C): open, and the page it shows
    property bool settingsOpen: false
    property string settingsPage: "appearance"

    function toggleSettings(page) {
        if (page)
            settingsPage = page;
        settingsOpen = !settingsOpen || !!page;
    }

    function closeLauncher() {
        launcherMode = "";
    }
}
