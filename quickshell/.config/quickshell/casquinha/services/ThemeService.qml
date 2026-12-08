pragma Singleton
pragma ComponentBehavior: Bound

// Theme pipeline (model from lyne-dots' ThemeService, GPL-3.0):
//
//   source ──► theme data { palette, hyprland, terminal } ──► apply everywhere
//
// Sources:
//   - "auto":   matugen on the wallpaper (casquinha/matugen/config.toml writes
//               three JSON files to ~/.cache/casquinha/matugen)
//   - "preset": a ready-made theme from casquinha/themes/<name>.json; the
//               wallpaper is left as is (colors and image are independent)
//
// Targets: the shell (Theme reads `palette`), Hyprland borders (hyprctl eval),
// kitty (current-theme.conf, toggle), Neovim palette file (toggle), GTK colors,
// Qt colors (qt6ct color scheme, used with the Fusion style; KDE apps such as
// Dolphin through a KDE color scheme put into kdeglobals), hyprtoolkit apps
// (hyprpolkitagent and other hypr* GUIs), Zathura (an include of its zathurarc),
// yazi (a flavor its theme.toml picks), Luciole (its colors.toml), tray icons
// (Papirus' panel icons, recolored for components/Tray.qml), folder icons
// (Tela's, recolored into the icon theme Casquinha-accent, which the
// Casquinha theme inherits).
//
// Settings (~/.config/casquinha/settings.json):
//   theme.mode "auto"|"preset", theme.preset, theme.prefer ("dominant" or a matugen --prefer value),
//   theme.applyKitty, theme.applyNeovim, theme.applyGtk, theme.applyQt, theme.applyHyprtoolkit, theme.applyZathura, theme.applyYazi,
//   theme.applyLuciole, theme.applyIcons,
//   wallpaper.path

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland

Singleton {
    id: root

    readonly property string home: Quickshell.env("HOME")
    readonly property string cacheDir: (Quickshell.env("XDG_CACHE_HOME") || home + "/.cache") + "/casquinha"
    readonly property string matugenConfig: Quickshell.shellDir + "/matugen/config.toml"
    readonly property string matugenOut: cacheDir + "/matugen"
    readonly property string themesDir: Quickshell.shellDir + "/themes"
    readonly property string kittyTheme: home + "/.config/kitty/current-theme.conf"
    // The kitty theme in place before casquinha wrote it (restored when off).
    readonly property string kittyBackup: home + "/.config/kitty/current-theme.conf.before-casquinha"
    readonly property string nvimPalette: cacheDir + "/nvim.json"
    readonly property string gtk3Css: home + "/.config/gtk-3.0/gtk.css"
    readonly property string gtk4Css: home + "/.config/gtk-4.0/gtk.css"
    // GtkSourceView style scheme (GNOME Text Editor's text area; bootstrap.sh
    // picks it)
    readonly property string sourceScheme: home + "/.local/share/gtksourceview-5/styles/casquinha.xml"
    // qt6ct.conf (dotfiles) points color_scheme_path here.
    readonly property string qtColors: home + "/.config/qt6ct/colors/casquinha.conf"
    // KDE apps (Dolphin, Ark) skip qt6ct's colors: kde-colors.py copies this
    // scheme into kdeglobals
    readonly property string kdeScheme: (Quickshell.env("XDG_DATA_HOME") || home + "/.local/share") + "/color-schemes/Casquinha.colors"
    readonly property string kdeColorsScript: Qt.resolvedUrl("../scripts/kde-colors.py").toString().replace("file://", "")
    readonly property string hyprtoolkitConf: home + "/.config/hypr/hyprtoolkit.conf"
    // zathurarc (dotfiles) includes it; the include takes no ~, so it sits
    // next to it
    readonly property string zathuraColors: home + "/.config/zathura/casquinha-colors"
    // yazi's theme.toml (dotfiles) picks this flavor
    readonly property string yaziFlavor: home + "/.config/yazi/flavors/casquinha.yazi/flavor.toml"
    // Luciole reads it live (its "auto" color scheme uses [colors])
    readonly property string lucioleColors: (Quickshell.env("XDG_CONFIG_HOME") || home + "/.config") + "/luciole/colors.toml"
    readonly property string iconAccentScript: Qt.resolvedUrl("../scripts/icon-accent.sh").toString().replace("file://", "")
    // Tray icons (components/Tray.qml): Papirus' panel icons in the palette
    readonly property string trayIconsScript: Qt.resolvedUrl("../scripts/tray-icons.sh").toString().replace("file://", "")
    readonly property string trayIconsDir: (Quickshell.env("XDG_CACHE_HOME") || home + "/.cache") + "/casquinha/tray-icons"
    // Bumped after each recolor: part of the icon URLs, past Qt's image cache
    property int trayIconsRev: 0
    // skwd-wall engine (WallpaperService.useSkwd): colors come from the scheme
    // skwd-wall writes on every theme change, whichever of its engines made it
    readonly property string skwdScheme: (Quickshell.env("XDG_CACHE_HOME") || home + "/.cache") + "/skwd-wall-v2/scheme.json"
    readonly property string skwdThemeScript: Qt.resolvedUrl("../scripts/skwd-theme.sh").toString().replace("file://", "")
    readonly property bool fromSkwd: WallpaperService.useSkwd && mode === "auto"

    readonly property string mode: Settings.get("theme.mode", "auto")
    readonly property string preset: Settings.get("theme.preset", "tokyonight")
    // Seed color pick: "dominant" (top-ranked, what ii used) or a matugen
    // --prefer value: saturation, less-saturation, darkness, lightness, value.
    readonly property string prefer: Settings.get("theme.prefer", "dominant")
    readonly property bool applyKitty: Settings.get("theme.applyKitty", true)
    // Terminal background tone for wallpaper colors (Material's `surface` is
    // near black): surface | surface_container_low | surface_container |
    // surface_container_high. Presets keep their own background.
    readonly property string terminalBackground: Settings.get("theme.terminalBackground", "surface_container")
    readonly property bool applyNeovim: Settings.get("theme.applyNeovim", true)
    readonly property bool applyGtk: Settings.get("theme.applyGtk", true)
    readonly property bool applyQt: Settings.get("theme.applyQt", true)
    readonly property bool applyHyprtoolkit: Settings.get("theme.applyHyprtoolkit", true)
    readonly property bool applyZathura: Settings.get("theme.applyZathura", true)
    readonly property bool applyYazi: Settings.get("theme.applyYazi", true)
    readonly property bool applyLuciole: Settings.get("theme.applyLuciole", true)
    readonly property bool applyIcons: Settings.get("theme.applyIcons", true)

    // Wallpaper (an image or a video, see WallpaperService)
    readonly property string wallpaper: Settings.get("wallpaper.path", "")

    // Current theme data. `palette` keys (lyne format): background, surface0-3,
    // text, textReverse, subtext, subtextReverse, accent, success, warning,
    // error, muted, greyBlue, blueDark.
    property var palette: ({})
    property var hyprland: null
    property var terminal: null
    readonly property bool ready: palette.accent !== undefined

    // Theme presets available (file names without .json).
    property var presets: []

    // ------------------------------------------------------------ public API

    function setWallpaper(path: string): void {
        // A video from outside the picker's folder (skwd-wall) may have no
        // poster yet: made first, so every view that shows the still (lock
        // screen, login screen) finds it
        if (WallpaperService.isVideo(path)) {
            posterFirst.target = path;
            posterFirst.command = [WallpaperService.posterScript, path];
            posterFirst.running = true;
            return;
        }
        useWallpaper(path);
    }

    function useWallpaper(path: string): void {
        Settings.set("wallpaper.path", path);
        // From skwd-wall the colors come with its theme_done event (its
        // scheme isn't written yet when the wallpaper is)
        if (root.mode === "auto" && !root.fromSkwd)
            runMatugen(path);
    }

    Process {
        id: posterFirst
        property string target: ""
        // Without a poster the video still plays; only its still is missing
        onExited: root.useWallpaper(target)
    }

    function useWallpaperColors(): void {
        Settings.set("theme.mode", "auto");
        runMatugen(root.wallpaper);
    }

    function usePreset(name: string): void {
        Settings.set("theme.preset", name);
        Settings.set("theme.mode", "preset");
        loadPreset(name);
    }

    function reapply(): void {
        if (root.mode === "preset")
            loadPreset(root.preset);
        else
            runMatugen(root.wallpaper);
    }

    // ------------------------------------------------------------ sources

    function runMatugen(path: string): void {
        if (root.fromSkwd) {
            matugen.command = ["sh", root.skwdThemeScript, root.skwdScheme, root.matugenConfig, "-m", "dark"];
            matugen.running = true;
            return;
        }
        if (!path)
            return;
        const pick = root.prefer === "dominant" ? ["--source-color-index", "0"] : ["--prefer", root.prefer];
        const args = ["-m", "dark", "-c", root.matugenConfig].concat(pick);
        // A video: colors from its poster (made first when missing)
        matugen.command = WallpaperService.isVideo(path) ? ["sh", "-c", 'p=$("$1" "$2") && shift 2 && exec matugen image "$p" "$@"', "sh", WallpaperService.posterScript, path].concat(args) : ["matugen", "image", path].concat(args);
        matugen.running = true;
    }

    // skwd-wall rewrites its scheme on every theme change. Only one made for
    // the applied wallpaper counts: its theme bar also themes the wallpaper
    // selected in its picker, applied or not. A video's theme comes from a
    // frame skwd-wall saves under video-thumbs (a hashed name), so for a
    // video any of those counts.
    property string skwdApplied: wallpaper
    function skwdEvent(line: string): void {
        let e;
        try {
            e = JSON.parse(line);
        } catch (err) {
            return;
        }
        if (e.event === "skwd.wall.applied") {
            skwdApplied = e.data?.path ?? "";
        } else if (e.event === "skwd.wall.theme_done" && e.data?.ok) {
            const src = e.data.source ?? "";
            if (src === skwdApplied || (WallpaperService.isVideo(skwdApplied) && src.includes("/skwd-wall-v2/video-thumbs/")))
                skwdDebounce.restart();
        }
    }
    Process {
        id: skwdWatch
        running: root.fromSkwd
        command: ["skwd-helm", "watch"]
        stdout: SplitParser {
            onRead: line => root.skwdEvent(line)
        }
        // skwd-walld restarted (or not up yet): listen again
        onExited: if (root.fromSkwd)
            skwdRewatch.restart()
    }
    Timer {
        id: skwdRewatch
        interval: 3000
        onTriggered: skwdWatch.running = root.fromSkwd
    }
    Timer {
        id: skwdDebounce
        interval: 300
        onTriggered: root.runMatugen(root.wallpaper)
    }
    // Switching engines: the colors follow the new source
    onFromSkwdChanged: if (_started && mode === "auto")
        runMatugen(wallpaper)

    Process {
        id: matugen
        stderr: StdioCollector {
            onStreamFinished: if (text.includes("rror"))
                console.warn("[Theme] matugen:", text.trim())
        }
        onExited: code => {
            if (code !== 0) {
                console.warn("[Theme] matugen failed:", code);
                return;
            }
            readGenerated.running = true;
        }
    }

    // Joins matugen's three outputs into one theme-data object.
    Process {
        id: readGenerated
        command: ["sh", "-c", 'printf "{\\"palette\\":%s,\\"hyprland\\":%s,\\"terminal\\":%s}" "$(cat "$1/quickshell-palette.json")" "$(cat "$1/hyprland-colors.json")" "$(cat "$1/terminal-colors.json")"', "sh", root.matugenOut]
        stdout: StdioCollector {
            onStreamFinished: root.applyJson(text, "wallpaper")
        }
    }

    function loadPreset(name: string): void {
        presetFile.path = "";
        presetFile.path = root.themesDir + "/" + name + ".json";
    }

    FileView {
        id: presetFile
        onLoaded: root.applyJson(text(), "preset " + path)
        onLoadFailed: console.warn("[Theme] preset not found:", path)
    }

    Process {
        id: listPresets
        running: true
        command: ["sh", "-c", 'for f in "$1"/*.json; do [ -e "$f" ] && basename "$f" .json; done', "sh", root.themesDir]
        stdout: StdioCollector {
            onStreamFinished: root.presets = text.split("\n").filter(x => x)
        }
    }

    // ------------------------------------------------------------ apply

    function applyJson(json: string, from: string): void {
        let data;
        try {
            data = JSON.parse(json);
        } catch (e) {
            console.warn("[Theme] invalid theme data from", from, e);
            return;
        }
        apply(data);
    }

    function apply(data): void {
        if (!data?.palette)
            return;
        root.palette = data.palette;
        root.hyprland = data.hyprland ?? null;
        root.terminal = data.terminal ?? null;
        applyHyprland();
        if (root.applyKitty)
            applyKittyTheme();
        if (root.applyNeovim)
            writeNeovimPalette();
        else
            removeNeovimPalette();
        if (root.applyGtk)
            applyGtkColors();
        if (root.applyQt)
            applyQtColors();
        if (root.applyHyprtoolkit)
            writeHyprtoolkitTheme();
        if (root.applyZathura)
            writeZathuraColors();
        else
            removeZathuraColors();
        if (root.applyYazi)
            writeYaziFlavor();
        else
            removeYaziFlavor();
        if (root.applyLuciole)
            writeLucioleColors();
        else
            removeLucioleColors();
        writeTrayIcons();
        if (root.applyIcons)
            writeIconAccent();
        else
            removeIconAccent();
    }

    // Hyprland keeps eval'd colors only in memory: re-send after a reload.
    Connections {
        target: Hyprland
        function onRawEvent(event) {
            if (event.name === "configreloaded")
                root.applyHyprland();
        }
    }

    function applyHyprland(): void {
        const c = root.hyprland;
        if (!c)
            return;
        const col = [];
        if (c.activeBorder)
            col.push(`active_border = "rgba(${c.activeBorder})"`);
        if (c.inactiveBorder)
            col.push(`inactive_border = "rgba(${c.inactiveBorder})"`);
        const parts = [];
        if (col.length)
            parts.push(`general = { col = { ${col.join(", ")} } }`);
        if (c.shadowColor)
            parts.push(`decoration = { shadow = { color = "rgba(${c.shadowColor})" } }`);
        if (parts.length)
            Quickshell.execDetached(["hyprctl", "eval", `hl.config({ ${parts.join(", ")} })`]);
    }

    function applyKittyTheme(): void {
        const t = root.terminal;
        if (!t)
            return;
        const bg = t.backgrounds?.[root.terminalBackground] ?? t.background;
        const lines = ["# vim:ft=kitty", "# Generated by casquinha ThemeService. Turn theme.applyKitty off to restore your own.", "", `background ${bg}`, `foreground ${t.foreground}`, `selection_background ${t.selectionBackground}`, `selection_foreground ${t.selectionForeground}`, `url_color ${t.urlColor}`, `cursor ${t.cursor}`, `cursor_text_color ${t.backgrounds ? bg : t.cursorTextColor}`, "", `active_tab_background ${t.activeTabBackground}`, `active_tab_foreground ${t.activeTabForeground}`, `inactive_tab_background ${t.inactiveTabBackground}`, `inactive_tab_foreground ${t.inactiveTabForeground}`, `active_border_color ${t.activeBorderColor}`, `inactive_border_color ${t.inactiveBorderColor}`, ""];
        for (let i = 0; i <= 17; i++) {
            if (t["color" + i])
                lines.push(`color${i} ${t["color" + i]}`);
        }
        // Back up the user's own theme once, write atomically, reload kitty.
        writer.write(root.kittyTheme, lines.join("\n") + "\n", root.kittyBackup, "pkill -USR1 -x kitty");
    }

    // Restores the kitty theme that was there before casquinha (toggle off).
    function restoreKitty(): void {
        Quickshell.execDetached(["sh", "-c", '[ -f "$2" ] && mv -f "$2" "$1" && pkill -USR1 -x kitty; true', "sh", root.kittyTheme, root.kittyBackup]);
    }

    // Neovim: the user's tokyonight config reads this file (on_colors) when it
    // exists. Running instances reload their colorscheme through their server
    // socket. With theme.applyNeovim off the file is removed (plain tokyonight).
    function writeNeovimPalette(): void {
        const t = root.terminal ?? {};
        const data = {
            palette: root.palette,
            terminal: t,
            background: t.backgrounds?.[root.terminalBackground] ?? t.background ?? root.palette.background
        };
        writer.write(root.nvimPalette, JSON.stringify(data, null, 2) + "\n", "", root.nvimReloadCmd);
    }

    function removeNeovimPalette(): void {
        Quickshell.execDetached(["sh", "-c", 'rm -f "$1"; ' + root.nvimReloadCmd, "sh", root.nvimPalette]);
    }

    // Re-runs `colorscheme <current>` in every running Neovim (lyne's approach).
    readonly property string nvimReloadCmd: 'for s in "${XDG_RUNTIME_DIR:-/run/user/$(id -u)}"/nvim.*.0; do [ -S "$s" ] && nvim --server "$s" --remote-send "<Cmd>lua if vim.g.colors_name then vim.cmd.colorscheme(vim.g.colors_name) end<CR>" >/dev/null 2>&1 & done; wait'

    function applyGtkColors(): void {
        const p = root.palette;
        const pairs = [["accent_color", p.accent], ["accent_bg_color", p.accent], ["accent_fg_color", p.textReverse], ["window_bg_color", p.background], ["window_fg_color", p.text], ["view_bg_color", p.background], ["view_fg_color", p.text], ["headerbar_bg_color", p.surface0], ["headerbar_fg_color", p.subtext], ["card_bg_color", p.surface0], ["card_fg_color", p.text], ["popover_bg_color", p.surface0], ["popover_fg_color", p.text], ["dialog_bg_color", p.surface1], ["dialog_fg_color", p.text], ["sidebar_bg_color", p.surface1], ["sidebar_fg_color", p.subtext], ["destructive_bg_color", p.error], ["destructive_fg_color", p.textReverse], ["destructive_color", p.error], ["error_bg_color", p.error], ["error_fg_color", p.textReverse], ["error_color", p.error], ["success_bg_color", p.success], ["success_fg_color", p.textReverse], ["success_color", p.success], ["warning_bg_color", p.warning], ["warning_fg_color", p.textReverse], ["warning_color", p.warning]];
        const css = "/* Generated by casquinha ThemeService (theme.applyGtk). */\n" + pairs.filter(x => x[1]).map(x => `@define-color ${x[0]} ${x[1]};`).join("\n") + "\n";
        // GTK3 (adw-gtk3) tints a selection and keeps light text, but some
        // views paint the whole accent under it: every selection gets the
        // accent with its own text color
        const gtk3Selection = "\n.view:selected, iconview:selected, treeview.view:selected, .view text:selected, iconview text:selected, flowbox flowboxchild:selected {\n  background-color: @accent_bg_color;\n  color: @accent_fg_color;\n}\n";
        writer.write(root.gtk3Css, css + gtk3Selection, root.gtk3Css + ".before-casquinha", "");
        writer.write(root.gtk4Css, css, root.gtk4Css + ".before-casquinha", "");
        writeSourceScheme();
    }

    // GNOME Text Editor's text area: the window's background, so it reads
    // like the file manager next to it, with a light touch of color for code. Read
    // when the editor starts.
    function writeSourceScheme(): void {
        const p = root.palette;
        const style = (name, attrs) => `  <style name="${name}" ${Object.entries(attrs).map(([k, v]) => `${k}="${v}"`).join(" ")}/>`;
        const styles = [style("text", {
                foreground: p.text,
                background: p.background
            }), style("selection", {
                foreground: p.textReverse,
                background: p.accent
            }), style("cursor", {
                foreground: p.accent
            }), style("current-line", {
                background: p.surface0
            }), style("line-numbers", {
                foreground: p.muted,
                background: p.background
            }), style("current-line-number", {
                foreground: p.accent,
                background: p.surface0
            }), style("right-margin", {
                foreground: p.surface2,
                background: p.surface0
            }), style("draw-spaces", {
                foreground: p.surface3
            }), style("bracket-match", {
                foreground: p.accent,
                bold: "true"
            }), style("search-match", {
                foreground: p.textReverse,
                background: p.warning
            }), style("def:comment", {
                foreground: p.muted,
                italic: "true"
            }), style("def:string", {
                foreground: p.success
            }), style("def:keyword", {
                foreground: p.accent,
                bold: "true"
            }), style("def:constant", {
                foreground: p.warning
            }), style("def:type", {
                foreground: p.subtext,
                bold: "true"
            }), style("def:preprocessor", {
                foreground: p.accent
            }), style("def:error", {
                foreground: p.error,
                underline: "error"
            }), style("def:heading", {
                foreground: p.accent,
                bold: "true"
            }), style("def:emphasis", {
                italic: "true"
            }), style("def:strong-emphasis", {
                bold: "true"
            }), style("def:link-text", {
                foreground: p.accent,
                underline: "single"
            })];
        const xml = ['<?xml version="1.0" encoding="UTF-8"?>', "<!-- Generated by casquinha ThemeService (theme.applyGtk). -->", '<style-scheme id="casquinha" name="Casquinha" version="1.0">', "  <description>The theme's colors</description>", '  <metadata><property name="variant">dark</property></metadata>'].concat(styles, ["</style-scheme>", ""]);
        writer.write(root.sourceScheme, xml.join("\n"), "", "");
    }

    // qt6ct color scheme: one comma-separated list per color group, in
    // QPalette::ColorRole order. Running Qt apps pick it up when reopened.
    function applyQtColors(): void {
        const p = root.palette;
        const argb = c => "#ff" + String(c).replace("#", "").slice(0, 6);
        const roles = disabled => [
            disabled ? p.muted : p.text, // WindowText
            p.surface1, // Button
            p.surface3, // Light
            p.surface2, // Midlight
            p.background, // Dark
            p.surface0, // Mid
            disabled ? p.muted : p.text, // Text
            p.text, // BrightText
            disabled ? p.muted : p.text, // ButtonText
            p.surface0, // Base
            p.background, // Window
            "#000000", // Shadow
            disabled ? p.surface3 : p.accent, // Highlight
            disabled ? p.muted : p.textReverse, // HighlightedText
            p.accent, // Link
            p.subtext, // LinkVisited
            p.surface0, // AlternateBase: same as Base (no striped rows)
            p.background, // NoRole
            p.surface2, // ToolTipBase
            p.text, // ToolTipText
            p.muted, // PlaceholderText
            disabled ? p.surface3 : p.accent // Accent
        ].map(argb).join(", ");
        const conf = ["# Generated by casquinha ThemeService (theme.applyQt).", "[ColorScheme]", "active_colors=" + roles(false), "disabled_colors=" + roles(true), "inactive_colors=" + roles(false), ""].join("\n");
        writer.write(root.qtColors, conf, "", "");
        writeKdeScheme();
    }

    // A KDE color scheme from the palette, then applied to kdeglobals (with
    // the icon theme and the Fusion style, as qt6ct has them)
    function writeKdeScheme(): void {
        const p = root.palette;
        const t = root.terminal ?? {};
        const bg = t.backgrounds?.[root.terminalBackground] ?? t.background ?? p.background;
        const fg = {
            ForegroundNormal: p.text,
            ForegroundInactive: p.subtext,
            ForegroundActive: p.accent,
            ForegroundLink: p.accent,
            ForegroundVisited: p.subtext,
            ForegroundNegative: p.error,
            ForegroundNeutral: p.warning,
            ForegroundPositive: p.success,
            DecorationFocus: p.accent,
            DecorationHover: p.accent
        };
        const group = (name, normal, alternate, over) => [`[${name}]`, `BackgroundNormal=${normal}`, `BackgroundAlternate=${alternate}`].concat(Object.entries(Object.assign({}, fg, over ?? {})).map(([k, v]) => `${k}=${v}`), [""]);
        const onAccent = {
            ForegroundNormal: p.textReverse,
            ForegroundInactive: p.textReverse,
            ForegroundActive: p.textReverse,
            ForegroundLink: p.textReverse,
            ForegroundVisited: p.textReverse
        };
        const lines = ["# Generated by casquinha ThemeService (theme.applyQt).", "[General]", "Name=Casquinha", "ColorScheme=Casquinha", ""].concat(group("Colors:Window", p.background, p.surface0), group("Colors:View", bg, bg), group("Colors:Button", p.surface1, p.surface2), group("Colors:Selection", p.accent, p.accent, onAccent), group("Colors:Tooltip", p.surface2, p.surface1), group("Colors:Complementary", p.surface0, p.surface1), group("Colors:Header", p.background, p.surface0), group("Colors:Header][Inactive", p.background, p.surface0), ["[ColorEffects:Inactive]", "Enable=false", "", "[ColorEffects:Disabled]", "ColorEffect=0", "ContrastEffect=1", "ContrastAmount=0.5", "IntensityEffect=0", "", "[WM]", `activeBackground=${p.background}`, `activeForeground=${p.text}`, `inactiveBackground=${p.background}`, `inactiveForeground=${p.subtext}`, ""]);
        const apply = `python3 -I "${root.kdeColorsScript}" "${root.kdeScheme}" Casquinha Fusion`;
        writer.write(root.kdeScheme, lines.join("\n"), "", apply);
    }

    // hyprtoolkit (hyprpolkitagent, ...): read when each app starts.
    function writeHyprtoolkitTheme(): void {
        const p = root.palette;
        const c = x => "0xff" + String(x).replace("#", "").slice(0, 6);
        const conf = ["# Generated by casquinha ThemeService (theme.applyHyprtoolkit).", `background = ${c(p.background)}`, `base = ${c(p.surface0)}`, `alternate_base = ${c(p.surface1)}`, `text = ${c(p.text)}`, `bright_text = ${c(p.text)}`, `accent = ${c(p.accent)}`, `accent_secondary = ${c(p.subtext)}`, "icon_theme = Casquinha", "font_family = Google Sans Flex", "font_family_monospace = JetBrainsMono Nerd Font", ""].join("\n");
        writer.write(root.hyprtoolkitConf, conf, root.hyprtoolkitConf + ".before-casquinha", "");
    }

    // Zathura: the colors its zathurarc includes. Open windows read the file
    // again (`source` over D-Bus). The page stays white unless recolored
    // (Ctrl+R), then in the theme's colors.
    function writeZathuraColors(): void {
        const p = root.palette;
        // The kitty background (theme.terminalBackground), not Material's
        // near-black `background`
        const t = root.terminal ?? {};
        const bg = t.backgrounds?.[root.terminalBackground] ?? t.background ?? p.background;
        const rgba = (x, a) => {
            const h = String(x).replace("#", "");
            return `rgba(${parseInt(h.slice(0, 2), 16)},${parseInt(h.slice(2, 4), 16)},${parseInt(h.slice(4, 6), 16)},${a})`;
        };
        const set = [["default-bg", bg], ["default-fg", p.text], ["statusbar-bg", p.surface1], ["statusbar-fg", p.text], ["inputbar-bg", p.surface1], ["inputbar-fg", p.text], ["notification-bg", p.surface1], ["notification-fg", p.text], ["notification-error-bg", p.error], ["notification-error-fg", p.textReverse], ["notification-warning-bg", p.warning], ["notification-warning-fg", p.textReverse], ["completion-bg", p.surface1], ["completion-fg", p.text], ["completion-group-bg", p.surface2], ["completion-group-fg", p.subtext], ["completion-highlight-bg", p.accent], ["completion-highlight-fg", p.textReverse], ["index-bg", bg], ["index-fg", p.text], ["index-active-bg", p.accent], ["index-active-fg", p.textReverse], ["highlight-color", rgba(p.accent, 0.4)], ["highlight-active-color", rgba(p.accent, 0.7)], ["highlight-fg", p.textReverse], ["recolor-lightcolor", bg], ["recolor-darkcolor", p.text]];
        const lines = ["# Generated by casquinha ThemeService (theme.applyZathura)."].concat(set.filter(x => x[1]).map(x => `set ${x[0]} "${x[1]}"`), ["set recolor-keephue true", ""]);
        writer.write(root.zathuraColors, lines.join("\n"), "", root.zathuraReloadCmd);
    }

    function removeZathuraColors(): void {
        Quickshell.execDetached(["sh", "-c", 'rm -f "$1"; ' + root.zathuraReloadCmd, "sh", root.zathuraColors]);
    }

    readonly property string zathuraReloadCmd: 'busctl --user list --no-legend 2>/dev/null | awk \'$1 ~ /^org\\.pwmt\\.zathura\\.PID-/ {print $1}\' | while read -r n; do busctl --user call "$n" /org/pwmt/zathura org.pwmt.zathura ExecuteCommand s source >/dev/null 2>&1; done; true'

    // yazi: the accent where its preset uses blue (tabs, mode, borders,
    // the hovered row). File type colors are left to the terminal palette.
    // Read when yazi starts.
    function writeYaziFlavor(): void {
        const p = root.palette;
        const st = o => "{ " + Object.entries(o).map(([k, v]) => `${k} = ${typeof v === "string" ? `"${v}"` : v}`).join(", ") + " }";
        const on = c => ({
                fg: p.textReverse,
                bg: c,
                bold: true
            });
        const sections = {
            mgr: {
                cwd: {
                    fg: p.accent
                },
                // Own background: readable on the hovered (accent) row too
                find_keyword: {
                    fg: p.textReverse,
                    bg: p.warning,
                    bold: true
                },
                find_position: {
                    fg: p.accent,
                    bg: p.surface1,
                    bold: true,
                    italic: true
                },
                marker_copied: {
                    fg: p.success,
                    bg: p.success
                },
                marker_cut: {
                    fg: p.error,
                    bg: p.error
                },
                marker_marked: {
                    fg: p.subtext,
                    bg: p.subtext
                },
                marker_selected: {
                    fg: p.accent,
                    bg: p.accent
                },
                count_copied: on(p.success),
                count_cut: on(p.error),
                count_selected: on(p.accent),
                border_style: {
                    fg: p.surface2
                }
            },
            tabs: {
                active: on(p.accent),
                inactive: {
                    fg: p.accent,
                    bg: p.surface1
                }
            },
            mode: {
                normal_main: on(p.accent),
                normal_alt: {
                    fg: p.accent,
                    bg: p.surface1
                },
                select_main: on(p.success),
                select_alt: {
                    fg: p.success,
                    bg: p.surface1
                },
                unset_main: on(p.error),
                unset_alt: {
                    fg: p.error,
                    bg: p.surface1
                }
            },
            indicator: {
                parent: {
                    fg: p.text,
                    bg: p.surface2
                },
                current: {
                    fg: p.textReverse,
                    bg: p.accent
                }
            },
            status: {
                perm_sep: {
                    fg: p.muted
                },
                perm_type: {
                    fg: p.success
                },
                perm_read: {
                    fg: p.warning
                },
                perm_write: {
                    fg: p.error
                },
                perm_exec: {
                    fg: p.accent
                },
                progress_normal: {
                    fg: p.accent,
                    bg: p.surface1
                },
                progress_error: {
                    fg: p.warning,
                    bg: p.error
                }
            },
            which: {
                border: {
                    fg: p.accent
                },
                cand: {
                    fg: p.accent
                },
                rest: {
                    fg: p.muted
                },
                desc: {
                    fg: p.subtext
                },
                separator_style: {
                    fg: p.muted
                }
            },
            confirm: {
                border: {
                    fg: p.accent
                },
                title: {
                    fg: p.accent
                }
            },
            spot: {
                border: {
                    fg: p.accent
                },
                title: {
                    fg: p.accent
                },
                tbl_col: {
                    fg: p.accent
                },
                tbl_cell: {
                    fg: p.accent,
                    reversed: true
                }
            },
            notify: {
                title_info: {
                    fg: p.success
                },
                title_warn: {
                    fg: p.warning
                },
                title_error: {
                    fg: p.error
                }
            },
            pick: {
                border: {
                    fg: p.accent
                },
                active: {
                    fg: p.accent,
                    bold: true
                }
            },
            input: {
                border: {
                    fg: p.accent
                }
            },
            cmp: {
                border: {
                    fg: p.accent
                }
            },
            tasks: {
                border: {
                    fg: p.accent
                },
                hovered: {
                    fg: p.accent,
                    bold: true
                }
            },
            help: {
                border: {
                    fg: p.accent
                },
                chord: {
                    fg: p.accent
                },
                hovered: on(p.accent)
            }
        };
        const lines = ["# Generated by casquinha ThemeService (theme.applyYazi)."];
        for (const [name, keys] of Object.entries(sections)) {
            lines.push("", `[${name}]`);
            for (const [k, v] of Object.entries(keys))
                lines.push(`${k} = ${st(v)}`);
        }
        writer.write(root.yaziFlavor, lines.join("\n") + "\n", "", "");
    }

    function removeYaziFlavor(): void {
        Quickshell.execDetached(["rm", "-f", root.yaziFlavor]);
    }

    // Luciole: its 28 Material roles from the palette. The palette has no
    // container roles: they take the muted accent (greyBlue) with plain text.
    // Its hover defaults to the tertiary color; here it is the accent.
    function writeLucioleColors(): void {
        const p = root.palette;
        const roles = [["primary", p.accent], ["on_primary", p.textReverse], ["primary_container", p.greyBlue], ["on_primary_container", p.text], ["secondary", p.warning], ["on_secondary", p.textReverse], ["secondary_container", p.greyBlue], ["on_secondary_container", p.text], ["tertiary", p.success], ["on_tertiary", p.textReverse], ["tertiary_container", p.greyBlue], ["on_tertiary_container", p.text], ["error", p.error], ["on_error", p.textReverse], ["error_container", p.error], ["on_error_container", p.textReverse], ["surface", p.background], ["surface_container_low", p.background], ["surface_container", p.surface0], ["surface_container_high", p.surface1], ["surface_container_highest", p.surface2], ["on_surface", p.text], ["on_surface_variant", p.subtext], ["outline_variant", p.surface3], ["hover", p.accent], ["on_hover", p.textReverse], ["shadow", "#000000"], ["scrim", "#000000"]];
        const lines = ["# Generated by casquinha ThemeService (theme.applyLuciole).", "[colors]"].concat(roles.filter(x => x[1]).map(x => `${x[0]} = "${x[1]}"`), [""]);
        writer.write(root.lucioleColors, lines.join("\n"), "", "");
    }

    function removeLucioleColors(): void {
        Quickshell.execDetached(["rm", "-f", root.lucioleColors]);
    }

    // Folder icons in the accent, the folder's glyph in the text drawn over
    // the accent (light accents would hide a white one). Open GTK windows
    // and Luciole pick the new icons up.
    function writeIconAccent(): void {
        const p = root.palette;
        Quickshell.execDetached([root.iconAccentScript, p.accent, p.textReverse]);
    }

    function writeTrayIcons(): void {
        const p = root.palette;
        const c = x => String(x).slice(0, 7);
        trayIcons.command = [root.trayIconsScript, c(p.text), c(p.accent), c(p.warning), c(p.success), c(p.error)];
        trayIcons.running = false;
        trayIcons.running = true;
    }

    Process {
        id: trayIcons
        onExited: code => {
            if (code === 0)
                root.trayIconsRev++;
            else
                console.warn("[Theme] tray-icons.sh failed:", code);
        }
    }

    function removeIconAccent(): void {
        Quickshell.execDetached([root.iconAccentScript, "--remove"]);
    }

    // Small queue of file writes: atomic replace, optional one-time backup of
    // the user's own previous file (not one casquinha generated), optional
    // command afterwards. Content goes via env,
    // never interpolated into the shell script.
    QtObject {
        id: writer
        property var queue: []
        function write(path, content, backup, after) {
            queue = queue.concat([
                {
                    path,
                    content,
                    backup,
                    after
                }
            ]);
            if (!writeProc.running)
                next();
        }
        function next() {
            if (queue.length === 0)
                return;
            const job = queue[0];
            queue = queue.slice(1);
            writeProc.environment = {
                "CASQ_CONTENT": job.content
            };
            writeProc.command = ["sh", "-c", 'mkdir -p "$(dirname "$1")" && { [ -z "$2" ] || [ -e "$2" ] || [ ! -e "$1" ] || grep -qs "Generated by casquinha" "$1" || cp -p "$1" "$2"; } && printf "%s" "$CASQ_CONTENT" > "$1.tmp" && mv -f "$1.tmp" "$1" && { [ -z "$3" ] || sh -c "$3"; }; true', "sh", job.path, job.backup, job.after];
            writeProc.running = true;
        }
    }
    Process {
        id: writeProc
        onExited: writer.next()
    }

    // ------------------------------------------------------------ default wallpaper

    // No wallpaper yet (a fresh install) or its file is gone: default.* in
    // the wallpaper folder (bootstrap.sh copies the repo's), else the first
    // one there. Checked once, when settings and the folder's list are in.
    property bool _checkedWallpaper: false
    readonly property bool _canCheckWallpaper: Settings.loaded && WallpaperService.images.length > 0
    on_CanCheckWallpaperChanged: if (_canCheckWallpaper && !_checkedWallpaper) {
        _checkedWallpaper = true;
        if (root.wallpaper === "")
            pickDefaultWallpaper();
        else
            wallpaperExists.running = true;
    }

    Process {
        id: wallpaperExists
        command: ["test", "-e", root.wallpaper]
        onExited: code => {
            if (code !== 0)
                root.pickDefaultWallpaper();
        }
    }

    function pickDefaultWallpaper(): void {
        const images = WallpaperService.images;
        const pick = images.find(p => /\/default\.[^/]+$/.test(p)) ?? images[0];
        if (pick)
            setWallpaper(pick);
    }

    // ------------------------------------------------------------ startup

    // Apply once at startup, when settings are read and (for wallpaper
    // colors) the wallpaper path is known.
    property bool _started: false
    readonly property bool _canStart: Settings.loaded && (root.mode === "preset" || root.wallpaper !== "")
    on_CanStartChanged: if (_canStart && !_started) {
        _started = true;
        reapply();
    }
}
