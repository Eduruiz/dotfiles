pragma Singleton
pragma ComponentBehavior: Bound

// The lock screen's state and password check (PAM, the `login` service).
//
// lock() locks the session (ext-session-lock: Hyprland keeps it locked even
// if casquinha crashes; a lock can then be put back with
// `qs -c casquinha ipc call lock lock`). The password unlocks it after the
// screen's own fade.
//
// The accepted password also unlocks the login keyring
// (scripts/keyring-unlock.py), which holds the Default keyring's password: greetd's PAM
// doesn't unlock it, and the autologin boot has no password to give it.
//
// Locked from the start: the boot session (greetd's autologin, see
// system/greetd) leaves $XDG_RUNTIME_DIR/casquinha-start-locked, which
// casquinha removes as it locks, so a restart later doesn't lock again.

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Pam
import Quickshell.Hyprland

Singleton {
    id: root

    property bool locked: false
    // idle | busy | failed | done (accepted, fading out)
    property string status: "idle"
    property string message: ""
    property string _password: ""
    // Kept until PAM accepts it, for the keyring
    property string _keyringPassword: ""

    // The monitor with the password field: the login screen's (Settings ›
    // Login screen › Password on), else the one focused when it locked
    property string focusedAtLock: ""
    readonly property string primaryMonitor: {
        const names = Quickshell.screens.map(s => s.name);
        if (names.includes(GreeterSync.monitor))
            return GreeterSync.monitor;
        return names.includes(focusedAtLock) ? focusedAtLock : (names[0] ?? "");
    }

    // Hyprland gives the keyboard to the lock surface under the cursor:
    // the cursor goes to the field's monitor (Settings load a moment after
    // a boot lock, so this follows a change while locked)
    function focusPrimary(): void {
        if (primaryMonitor !== "")
            Hyprland.dispatch(`hl.dsp.focus({ monitor = "${primaryMonitor}" })`);
    }
    onPrimaryMonitorChanged: if (locked)
        focusPrimary()

    readonly property string startMarker: Quickshell.env("XDG_RUNTIME_DIR") + "/casquinha-start-locked"

    function lock(): void {
        if (locked)
            return;
        status = "idle";
        message = "";
        focusedAtLock = Hyprland.focusedMonitor?.name ?? "";
        focusPrimary();
        locked = true;
    }

    function unlock(password: string): void {
        if (!locked || status === "busy" || status === "done")
            return;
        message = "";
        status = "busy";
        _password = password;
        _keyringPassword = password;
        if (!pam.start())
            fail("Couldn't start the password check");
    }

    function fail(text: string): void {
        _password = "";
        _keyringPassword = "";
        message = text;
        status = "failed";
    }

    PamContext {
        id: pam
        config: "login"

        onResponseRequiredChanged: {
            if (!responseRequired)
                return;
            respond(root._password);
            root._password = "";
        }
        onCompleted: result => {
            root._password = "";
            if (result === PamResult.Success) {
                root.unlockKeyring();
                root.status = "done";
                fadeOut.restart();
            } else {
                root.fail(result === PamResult.MaxTries ? "Too many tries: wait a moment" : "Wrong password");
            }
        }
        onError: error => root.fail(PamError.toString(error))
    }

    readonly property string keyringScript: Qt.resolvedUrl("../scripts/keyring-unlock.py").toString().replace("file://", "")

    // The script reads the password on stdin until it closes
    function unlockKeyring(): void {
        const password = _keyringPassword;
        _keyringPassword = "";
        if (password === "" || keyring.running)
            return;
        keyring.pending = password;
        keyring.running = true;
    }

    Process {
        id: keyring
        property string pending: ""
        command: ["python3", "-I", root.keyringScript]
        stdinEnabled: true
        onStarted: {
            write(pending);
            pending = "";
            stdinEnabled = false;
        }
        onExited: stdinEnabled = true
    }

    // The screen fades its content out first (LockScreen)
    Timer {
        id: fadeOut
        interval: 350
        onTriggered: {
            root.locked = false;
            root.status = "idle";
        }
    }

    // Boot session: lock right away, and only once
    Process {
        running: true
        command: ["sh", "-c", 'test -e "$1" && rm -f "$1"', "sh", root.startMarker]
        onExited: code => {
            if (code === 0)
                root.lock();
        }
    }
}
