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
// Qt colors (qt6ct color scheme, used with the Fusion style), hyprtoolkit apps
// (hyprpolkitagent and other hypr* GUIs), Zathura (an include of its zathurarc).
//
// Settings (~/.config/casquinha/settings.json):
//   theme.mode "auto"|"preset", theme.preset, theme.prefer ("dominant" or a matugen --prefer value),
//   theme.applyKitty, theme.applyNeovim, theme.applyGtk, theme.applyQt, theme.applyHyprtoolkit, theme.applyZathura,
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
    // qt6ct.conf (dotfiles) points color_scheme_path here.
    readonly property string qtColors: home + "/.config/qt6ct/colors/casquinha.conf"
    readonly property string hyprtoolkitConf: home + "/.config/hypr/hyprtoolkit.conf"
    // zathurarc (dotfiles) includes it; the include takes no ~, so it sits
    // next to it
    readonly property string zathuraColors: home + "/.config/zathura/casquinha-colors"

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
        Settings.set("wallpaper.path", path);
        if (root.mode === "auto")
            runMatugen(path);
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
        if (!path)
            return;
        const pick = root.prefer === "dominant" ? ["--source-color-index", "0"] : ["--prefer", root.prefer];
        const args = ["-m", "dark", "-c", root.matugenConfig].concat(pick);
        // A video: colors from its poster (made first when missing)
        matugen.command = WallpaperService.isVideo(path) ? ["sh", "-c", 'p=$("$1" "$2") && shift 2 && exec matugen image "$p" "$@"', "sh", WallpaperService.posterScript, path].concat(args) : ["matugen", "image", path].concat(args);
        matugen.running = true;
    }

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
        writer.write(root.gtk3Css, css, root.gtk3Css + ".before-casquinha", "");
        writer.write(root.gtk4Css, css, root.gtk4Css + ".before-casquinha", "");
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
            p.surface1, // AlternateBase
            p.background, // NoRole
            p.surface2, // ToolTipBase
            p.text, // ToolTipText
            p.muted, // PlaceholderText
            disabled ? p.surface3 : p.accent // Accent
        ].map(argb).join(", ");
        const conf = ["# Generated by casquinha ThemeService (theme.applyQt).", "[ColorScheme]", "active_colors=" + roles(false), "disabled_colors=" + roles(true), "inactive_colors=" + roles(false), ""].join("\n");
        writer.write(root.qtColors, conf, "", "");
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
