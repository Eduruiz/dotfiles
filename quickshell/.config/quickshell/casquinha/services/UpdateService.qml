pragma Singleton
pragma ComponentBehavior: Bound

// Pending updates: pacman (checkupdates, no root), Flatpak, and the shell's
// git checkouts (oh-my-zsh and its custom themes/plugins). Warnings come from
// Arch news published since the last full upgrade and from rules on the
// package names (reboot, hyprpm rebuild, Qt). Updates run in a floating
// kitty (visible output, sudo prompt); when it closes, everything is checked
// again.
//
// Checks: a minute after the shell starts, then every hour, and when the
// panel opens (if the last one is older than 10 minutes).
//
//   qs -c casquinha ipc call updates toggle | check | status

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland

Singleton {
    id: root

    // ---------------------------------------------------------------- state

    // Monitor where the panel is open ("" = closed)
    property string popupOn: ""

    property bool checking: _pending > 0
    property real lastCheck: 0
    property int _pending: 0

    // [{ name, from, to, change: major|minor|patch|rebuild, warn: bool,
    //    built: ms (build date of the new version, ~ when it reached the repos) }]
    property var pacman: []
    property real downloadSize: 0
    property string pacmanError: ""
    // .pacnew files waiting for a merge (pacdiff)
    property var pacnew: []
    // Full upgrade before the current one, from pacman.log (ms)
    property real lastUpgrade: 0
    // Arch news since lastUpgrade: [{ title, link, date }]
    property var news: []
    property var _allNews: []

    // [{ name, id, from, to }]
    property var flatpak: []
    property string flatpakError: ""

    // [{ name, dir, behind }]
    property var shell: []

    // Which update runs right now ("" = none): pacman | flatpak | shell | all
    property string running: ""

    readonly property int total: pacman.length + flatpak.length + shell.length

    // Notices from package names: [{ text, packages: [names] }]
    readonly property var warnings: {
        const names = pacman.map(p => p.name);
        const out = [];
        for (const rule of root.rules) {
            if (rule.unless && names.some(n => rule.unless.test(n)))
                continue;
            const hits = names.filter(n => rule.match.test(n));
            if (hits.length > 0)
                out.push({
                    text: rule.text,
                    packages: hits
                });
        }
        return out;
    }
    readonly property bool hasWarnings: warnings.length > 0 || news.length > 0

    readonly property var rules: [
        {
            match: /^linux(-lts|-zen|-hardened)?$/,
            text: "Reboot after updating (new kernel)"
        },
        {
            match: /^hyprland$/,
            text: "Hyprland plugins are rebuilt after the update (hyprpm)"
        },
        {
            match: /^qt6-(base|declarative|wayland)$/,
            unless: /^quickshell$/,
            text: "Quickshell was built against the old Qt: restart the shell after updating, expect a quickshell rebuild"
        },
        {
            match: /^(glibc|systemd|mesa|nvidia.*)$/,
            text: "Reboot recommended (core system library)"
        }
    ]

    // ---------------------------------------------------------------- API

    function togglePopup(monitorName) {
        popupOn = popupOn === monitorName ? "" : monitorName;
        if (popupOn !== "" && Date.now() - lastCheck > 10 * 60 * 1000)
            check();
    }

    function check() {
        if (checking || running !== "")
            return;
        _pending = 4;
        pacmanProc.running = true;
        flatpakProc.running = true;
        shellProc.running = true;
        newsProc.running = true;
    }

    // kind: pacman | flatpak | shell | all
    function update(kind) {
        if (running !== "")
            return;
        const parts = [];
        if ((kind === "pacman" || kind === "all") && pacman.length > 0)
            parts.push(root.pacmanScript);
        if ((kind === "flatpak" || kind === "all") && flatpak.length > 0)
            parts.push('step "Flatpak"; flatpak update');
        if ((kind === "shell" || kind === "all") && shell.length > 0)
            parts.push(shell.map(r => `step ${JSON.stringify(r.name)}; git -C ${JSON.stringify(r.dir)} pull --ff-only`).join("\n"));
        if (parts.length === 0)
            return;
        running = kind;
        // The panel lets go of the keyboard so the terminal gets it (sudo
        // prompt); it shows the result when opened again
        popupOn = "";
        const script = root.scriptHeader + parts.join("\n") + root.scriptFooter;
        updateProc.command = ["kitty", "--class", "casquinha-updates", "--title", "Updates", "bash", "-c", script];
        updateProc.running = true;
    }

    // ---------------------------------------------------------------- update scripts

    readonly property string scriptHeader: 'step() { printf "\\n\\033[1;34m:: %s\\033[0m\\n" "$1"; }\n'
    // Tells the shell the update is over (fresh check right away, while the
    // terminal still shows the output), then waits for a key
    readonly property string scriptFooter: '\nqs -c casquinha ipc call updates finished >/dev/null 2>&1\nprintf "\\n\\033[1mDone.\\033[0m Press any key to close"; read -rsn1\n'
    // hyprpm rebuilds plugins only when Hyprland itself changed
    readonly property string pacmanScript: 'step "Pacman"
before=$(pacman -Q hyprland 2>/dev/null)
sudo pacman -Syu
if [ -n "$before" ] && [ "$(pacman -Q hyprland 2>/dev/null)" != "$before" ]; then
    step "Hyprland plugins (hyprpm)"
    hyprpm update
fi
pacnew=$(pacdiff -o 2>/dev/null | wc -l)
[ "$pacnew" -gt 0 ] && printf "\\n%s .pacnew files to review: sudo pacdiff -s\\n" "$pacnew"'

    // Also when the terminal is closed early (the footer never ran)
    Process {
        id: updateProc
        onExited: root._finished()
    }

    function _finished() {
        if (running === "")
            return;
        running = "";
        check();
    }

    // ---------------------------------------------------------------- checks

    function _done() {
        _pending = Math.max(0, _pending - 1);
        if (_pending === 0)
            lastCheck = Date.now();
    }

    // checkupdates exits 0 with updates, 2 without, 1 on failure. Lines:
    // "name old -> new", then "@size N", "@last <ISO date>", "@pacnew <path>"
    Process {
        id: pacmanProc
        command: ["sh", "-c", 'out=$(checkupdates); rc=$?
[ $rc -eq 1 ] && exit 1
[ -n "$out" ] && printf "%s\\n" "$out"
if [ $rc -eq 0 ]; then
    db="${TMPDIR:-/tmp}/checkup-db-$(id -u)/"
    # Build date of each new version (epoch): how long it has been out
    LC_ALL=C pacman -Si --dbpath "$db" --logfile /dev/null $(printf "%s\\n" "$out" | cut -d" " -f1) 2>/dev/null \\
        | awk -F" : " "/^Name/ { n = \\$2 } /^Build Date/ { print n \\"\\t\\" \\$2 }" \\
        | while IFS="$(printf "\\t")" read -r n d; do printf "@built %s %s\\n" "$n" "$(date -d "$d" +%s)"; done
    printf "@size %s\\n" "$(pacman -Sup --dbpath "${TMPDIR:-/tmp}/checkup-db-$(id -u)/" --logfile /dev/null --print-format "%s" 2>/dev/null | awk "{ s += \\$1 } END { print s + 0 }")"
fi
printf "@last %s\\n" "$(grep -h "starting full system upgrade" /var/log/pacman.log | tail -1 | cut -c2-25)"
pacdiff -o 2>/dev/null | sed "s/^/@pacnew /"
exit 0']
        stdout: StdioCollector {
            onStreamFinished: root._parsePacman(text)
        }
        onExited: code => {
            root.pacmanError = code === 0 ? "" : "Could not check (offline?)";
            root._done();
        }
    }

    function _parsePacman(text) {
        const pkgs = [];
        const pacnew = [];
        const built = {};
        let size = 0;
        for (const line of text.split("\n")) {
            if (line.startsWith("@size "))
                size = Number(line.slice(6)) || 0;
            else if (line.startsWith("@last "))
                lastUpgrade = Date.parse(line.slice(6)) || 0;
            else if (line.startsWith("@pacnew "))
                pacnew.push(line.slice(8));
            else if (line.startsWith("@built ")) {
                const [, name, epoch] = line.split(" ");
                built[name] = Number(epoch) * 1000;
            }
            else {
                const m = line.match(/^(\S+) (\S+) -> (\S+)$/);
                if (m)
                    pkgs.push({
                        name: m[1],
                        from: m[2],
                        to: m[3],
                        change: changeKind(m[2], m[3])
                    });
            }
        }
        for (const p of pkgs)
            p.built = built[p.name] ?? 0;
        // Packages a warning points at go first
        for (const p of pkgs)
            p.warn = rules.some(r => r.match.test(p.name) && !(r.unless && pkgs.some(q => r.unless.test(q.name))));
        pkgs.sort((a, b) => (b.warn - a.warn) || a.name.localeCompare(b.name));
        pacman = pkgs;
        downloadSize = size;
        root.pacnew = pacnew;
        _filterNews();
    }

    // Which part of the version changes: "1.2.3-1" → "2.0-1" is major,
    // → "1.3" minor, → "1.2.4" patch, → "1.2.3-2" rebuild (pkgrel only)
    function changeKind(from, to) {
        const split = v => {
            const noEpoch = v.includes(":") ? v.slice(v.indexOf(":") + 1) : v;
            const dash = noEpoch.lastIndexOf("-");
            return {
                ver: dash < 0 ? noEpoch : noEpoch.slice(0, dash),
                epoch: v.includes(":") ? v.slice(0, v.indexOf(":")) : ""
            };
        };
        const a = split(from), b = split(to);
        if (a.epoch !== b.epoch)
            return "major";
        if (a.ver === b.ver)
            return "rebuild";
        const pa = a.ver.split(/[._+]/), pb = b.ver.split(/[._+]/);
        const i = pa.findIndex((x, k) => x !== pb[k]);
        return i === 0 ? "major" : i === 1 ? "minor" : "patch";
    }

    // Tab-separated: updates (application, version, name), "@installed",
    // then installed refs (application, version)
    Process {
        id: flatpakProc
        command: ["sh", "-c", "flatpak remote-ls --updates --columns=application,version,name || exit 1; echo @installed; flatpak list --columns=application,version"]
        stdout: StdioCollector {
            onStreamFinished: {
                const [updates, installed] = text.split("@installed\n");
                const current = {};
                for (const line of (installed ?? "").split("\n")) {
                    const [id, version] = line.split("\t");
                    if (id)
                        current[id] = version ?? "";
                }
                root.flatpak = (updates ?? "").split("\n").filter(l => l.trim() !== "").map(line => {
                    const [id, version, name] = line.split("\t");
                    return {
                        id: id,
                        name: name || id,
                        from: current[id] ?? "",
                        to: version ?? ""
                    };
                }).sort((a, b) => a.name.localeCompare(b.name));
            }
        }
        onExited: code => {
            root.flatpakError = code === 0 ? "" : "Could not check (offline?)";
            root._done();
        }
    }

    // oh-my-zsh and every git checkout under its custom themes/plugins:
    // "name<TAB>dir<TAB>commits behind" for those behind their upstream
    Process {
        id: shellProc
        command: ["sh", "-c", 'zsh_dir="${ZSH:-$HOME/.oh-my-zsh}"
for d in "$zsh_dir" "$zsh_dir"/custom/themes/* "$zsh_dir"/custom/plugins/*; do
    [ -d "$d/.git" ] || continue
    git -C "$d" fetch -q 2>/dev/null || continue
    n=$(git -C "$d" rev-list --count "HEAD..@{u}" 2>/dev/null) || continue
    [ "$n" -gt 0 ] && printf "%s\\t%s\\t%s\\n" "$(basename "$d" | sed "s/^\\.//")" "$d" "$n"
done
exit 0']
        stdout: StdioCollector {
            onStreamFinished: root.shell = text.split("\n").filter(l => l !== "").map(line => {
                const [name, dir, behind] = line.split("\t");
                return {
                    name: name,
                    dir: dir,
                    behind: Number(behind)
                };
            })
        }
        onExited: root._done()
    }

    // Arch news feed (RSS): kept whole, filtered against lastUpgrade
    Process {
        id: newsProc
        command: ["curl", "-s", "--max-time", "20", "https://archlinux.org/feeds/news/"]
        stdout: StdioCollector {
            onStreamFinished: {
                const decode = s => s.replace(/&lt;/g, "<").replace(/&gt;/g, ">").replace(/&quot;/g, '"').replace(/&#39;/g, "'").replace(/&amp;/g, "&");
                const items = [];
                // No String.matchAll in Qt's JS engine
                const itemRe = /<item>([\s\S]*?)<\/item>/g;
                let m;
                while ((m = itemRe.exec(text)) !== null) {
                    const get = tag => (m[1].match(new RegExp(`<${tag}>([\\s\\S]*?)</${tag}>`)) ?? [])[1] ?? "";
                    items.push({
                        title: decode(get("title")),
                        link: get("link"),
                        date: Date.parse(get("pubDate")) || 0
                    });
                }
                root._allNews = items;
                root._filterNews();
            }
        }
        onExited: root._done()
    }

    // News only matter while pacman has something to install
    function _filterNews() {
        news = pacman.length === 0 || lastUpgrade === 0 ? [] : _allNews.filter(n => n.date > lastUpgrade);
    }

    // ---------------------------------------------------------------- schedule

    Timer {
        interval: 60 * 1000
        running: true
        onTriggered: root.check()
    }
    Timer {
        interval: 60 * 60 * 1000
        running: true
        repeat: true
        onTriggered: root.check()
    }

    IpcHandler {
        target: "updates"
        function toggle(): void {
            root.togglePopup(Hyprland.focusedMonitor?.name ?? "");
        }
        function check(): void {
            root.check();
        }
        // Called by the update script when it's done
        function finished(): void {
            root._finished();
        }
        function status(): string {
            return `pacman ${root.pacman.length}, flatpak ${root.flatpak.length}, shell ${root.shell.length}, news ${root.news.length}, warnings ${root.warnings.length}${root.checking ? " (checking)" : ""}`; // i18n-ignore
        }
    }
}
