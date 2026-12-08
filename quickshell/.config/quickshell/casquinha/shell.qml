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
import qs.modules.background
import qs.modules.bar
import qs.modules.launcher
import qs.modules.notifications
import qs.modules.osd
import qs.modules.clipboard
import qs.modules.keybinds
import qs.modules.session
import qs.modules.screenshot
import qs.modules.settings
import qs.modules.record
import qs.modules.lock

ShellRoot {
    // First, so a boot that starts locked locks before anything shows
    LockScreen {}

    // The wallpaper comes up first; everything else loads in the background
    // right after (about 2 s at login), so the screen goes black → wallpaper
    // → bar instead of staying black until the whole shell is ready.
    // Off while skwd-wall draws the wallpaper (WallpaperService.engine).
    LazyLoader {
        active: !WallpaperService.useSkwd
        Background {}
    }

    LazyLoader {
        id: rest
        loading: true

        Scope {
            // Exposed for the screenshot shortcuts below
            readonly property alias screenshot: screenshot

            // Services that must exist from startup (QML singletons are
            // created on first access): IPC targets, the notification server,
            // OSD watchers.
            Component.onCompleted: {
                void BrightnessService.available;
                void AudioService.volume;
                void OsdService.shown;
                void NotificationService.count;
                void PowerService.actions;
                void RecordService.recording;
                void GreeterSync.enabled;
                void UpdateService.total;
            }

            Bar {}
            QuickLauncher {}
            AppDrawer {}
            NotificationOverlay {}
            OsdOverlay {}
            ClipboardPanel {}
            KeybindsPanel {}
            SessionMenu {}
            ScreenshotManager {
                id: screenshot
            }
            RecordOverlay {}
        }
    }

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

    // Super+V: hl.dsp.global("casquinha:clipboard") / qs -c casquinha ipc call clipboard toggle
    GlobalShortcut {
        appid: "casquinha"
        name: "clipboard"
        description: "Toggle clipboard history"
        onPressed: ShellState.toggleClipboard()
    }
    IpcHandler {
        target: "clipboard"
        function toggle(): void {
            ShellState.toggleClipboard();
        }
    }

    // Settings window, created only while open
    Loader {
        active: ShellState.settingsOpen
        sourceComponent: SettingsWindow {}
    }

    // Super+C: hl.dsp.global("casquinha:settings") / qs -c casquinha ipc call settings toggle
    GlobalShortcut {
        appid: "casquinha"
        name: "settings"
        description: "Toggle the settings window"
        onPressed: ShellState.toggleSettings("")
    }
    // qs -c casquinha ipc call lock lock (hypridle's lock_cmd); after a
    // crash with the session locked, this puts a lock screen back
    IpcHandler {
        target: "lock"
        function lock(): void {
            LockService.lock();
        }
        function status(): string {
            return LockService.locked ? "locked" : "unlocked";
        }
    }
    IpcHandler {
        target: "settings"
        function toggle(): void {
            ShellState.toggleSettings("");
        }
        // page: appearance | login | notifications | weather | capture | system
        function open(page: string): void {
            ShellState.toggleSettings(page);
        }
    }

    // Super+,: hl.dsp.global("casquinha:quicksettings") / qs -c casquinha ipc call quicksettings toggle
    GlobalShortcut {
        appid: "casquinha"
        name: "quicksettings"
        description: "Toggle quick settings"
        onPressed: ShellState.toggleQuickSettings(Hyprland.focusedMonitor?.name ?? "")
    }
    IpcHandler {
        target: "quicksettings"
        function toggle(): void {
            ShellState.toggleQuickSettings(Hyprland.focusedMonitor?.name ?? "");
        }
        // page: home | bluetooth | wifi | sound
        function open(page: string): void {
            ShellState.openQuickSettings(Hyprland.focusedMonitor?.name ?? "", page);
        }
    }

    // Super+M: hl.dsp.global("casquinha:media")
    GlobalShortcut {
        appid: "casquinha"
        name: "media"
        description: "Toggle media player"
        onPressed: MediaService.togglePopup(Hyprland.focusedMonitor?.name ?? "")
    }

    // Super+N: hl.dsp.global("casquinha:notifications")
    GlobalShortcut {
        appid: "casquinha"
        name: "notifications"
        description: "Toggle notification history"
        onPressed: NotificationService.toggleHistory(Hyprland.focusedMonitor?.name ?? "")
    }

    // qs -c casquinha ipc call theme presets | preset <name> | wallpaper-colors | wallpaper <path>
    IpcHandler {
        target: "theme"
        function presets(): string {
            return ThemeService.presets.join("\n");
        }
        function preset(name: string): void {
            ThemeService.usePreset(name);
        }
        function wallpaperColors(): void {
            ThemeService.useWallpaperColors();
        }
        function wallpaper(path: string): void {
            ThemeService.setWallpaper(path);
        }
    }

    // Ctrl+Alt+Delete: hl.dsp.global("casquinha:session") / qs -c casquinha ipc call power toggle
    GlobalShortcut {
        appid: "casquinha"
        name: "session"
        description: "Toggle session menu"
        onPressed: PowerService.toggle()
    }

    // Super+Shift+S: hl.dsp.global("casquinha:screenshot")
    GlobalShortcut {
        appid: "casquinha"
        name: "screenshot"
        description: "Screenshot (region, window, screen, color)"
        onPressed: rest.item?.screenshot.startCapture()
    }
    // Super+Shift+X: hl.dsp.global("casquinha:ocr") — select a region, text goes to the clipboard
    GlobalShortcut {
        appid: "casquinha"
        name: "ocr"
        description: "Copy text from a screen region (OCR)"
        onPressed: rest.item?.screenshot.startCaptureWith("ocr")
    }
    IpcHandler {
        target: "screenshot"
        function capture(): void {
            rest.item?.screenshot.startCapture();
        }
        function ocr(): void {
            rest.item?.screenshot.startCaptureWith("ocr");
        }
        function cancel(): void {
            rest.item?.screenshot.cancelCapture();
        }
    }

    // Screen recording (gpu-screen-recorder). Any of these stops a recording
    // (or its countdown) in progress.
    // Super+Shift+R: the screenshot tool in Record mode (region, window,
    // screen, audio, stickers) · Ctrl+Alt+R the focused screen at once ·
    // Super+Shift+Alt+R the same with the system sound on
    GlobalShortcut {
        appid: "casquinha"
        name: "recordRegion"
        description: "Record: pick what (toggle)"
        onPressed: RecordService.busy ? RecordService.stop() : rest.item?.screenshot.startRecordSetup()
    }
    GlobalShortcut {
        appid: "casquinha"
        name: "recordScreen"
        description: "Record the focused screen (toggle)"
        onPressed: RecordService.toggle("screen")
    }
    GlobalShortcut {
        appid: "casquinha"
        name: "recordScreenAudio"
        description: "Record the focused screen with audio (toggle)"
        onPressed: {
            if (!RecordService.busy)
                RecordService.setAudio(true);
            RecordService.toggle("screen");
        }
    }
    IpcHandler {
        target: "record"
        function region(): void {
            if (RecordService.busy)
                RecordService.stop();
            else
                rest.item?.screenshot.startRecordSetup();
        }
        function screen(): void {
            RecordService.toggle("screen");
        }
        function pause(): void {
            RecordService.pause();
        }
        function stop(): void {
            RecordService.stop();
        }
        function status(): string {
            return RecordService.recording ? (RecordService.paused ? "paused " : "recording ") + RecordService.formatElapsed() : RecordService.countdown > 0 ? "countdown " + RecordService.countdown : "idle";
        }
    }

    // Super+U: hl.dsp.global("casquinha:updates") / qs -c casquinha ipc call updates toggle
    GlobalShortcut {
        appid: "casquinha"
        name: "updates"
        description: "Toggle updates panel"
        onPressed: UpdateService.togglePopup(Hyprland.focusedMonitor?.name ?? "")
    }

    // Super+/: hl.dsp.global("casquinha:keybinds") / qs -c casquinha ipc call keybinds toggle
    GlobalShortcut {
        appid: "casquinha"
        name: "keybinds"
        description: "Toggle keybinds panel"
        onPressed: ShellState.toggleKeybinds()
    }
    IpcHandler {
        target: "keybinds"
        function toggle(): void {
            ShellState.toggleKeybinds();
        }
    }

    // Super+D: hl.dsp.global("casquinha:weather") / qs -c casquinha ipc call weather toggle
    GlobalShortcut {
        appid: "casquinha"
        name: "weather"
        description: "Toggle weather forecast"
        onPressed: WeatherService.togglePopup(Hyprland.focusedMonitor?.name ?? "")
    }

    // Super+.: hl.dsp.global("casquinha:emoji") — launcher in emoji mode
    GlobalShortcut {
        appid: "casquinha"
        name: "emoji"
        description: "Emoji picker"
        onPressed: ShellState.openLauncherWith(".")
    }
}
