pragma Singleton
pragma ComponentBehavior: Bound

// CPU (%), memory (%) and CPU temperature (°C), updated every 2s.

import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    property real cpu: 0      // 0–1
    property real memory: 0   // 0–1
    property real memoryUsedGiB: 0
    property real tempC: 0

    property var _lastCpu: null
    property string _tempPath: ""

    Timer {
        interval: 2000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: {
            stat.reload();
            meminfo.reload();
            if (root._tempPath !== "")
                temp.reload();
        }
    }

    FileView {
        id: stat
        path: "/proc/stat"
        onLoaded: {
            const f = text().split("\n")[0].trim().split(/\s+/).slice(1).map(Number);
            const idle = f[3] + f[4];
            const total = f.reduce((a, b) => a + b, 0);
            if (root._lastCpu) {
                const dt = total - root._lastCpu.total;
                const di = idle - root._lastCpu.idle;
                if (dt > 0)
                    root.cpu = Math.max(0, Math.min(1, 1 - di / dt));
            }
            root._lastCpu = {
                total,
                idle
            };
        }
    }

    FileView {
        id: meminfo
        path: "/proc/meminfo"
        onLoaded: {
            const kv = {};
            for (const line of text().split("\n")) {
                const m = line.match(/^(\w+):\s+(\d+)/);
                if (m)
                    kv[m[1]] = Number(m[2]);
            }
            if (kv.MemTotal) {
                const used = kv.MemTotal - kv.MemAvailable;
                root.memory = used / kv.MemTotal;
                root.memoryUsedGiB = used / 1048576;
            }
        }
    }

    // hwmon index changes across boots: look up the "coretemp" sensor once.
    Process {
        running: true
        command: ["sh", "-c", "for h in /sys/class/hwmon/hwmon*; do [ \"$(cat $h/name)\" = coretemp ] && echo $h/temp1_input && break; done"]
        stdout: StdioCollector {
            onStreamFinished: root._tempPath = text.trim()
        }
    }

    FileView {
        id: temp
        path: root._tempPath
        onLoaded: root.tempC = Number(text().trim()) / 1000
    }
}
