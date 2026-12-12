pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Services.Pam
import "../services"

// Session lock. Locks on the compositor "lock" action and after LUNARIA_LOCK_IDLE
// seconds of idle (default 300). If this process dies while locked the compositor
// keeps the session locked (ext-session-lock semantics).
Scope {
    id: root

    readonly property string userName: Quickshell.env("USER") || "user"
    readonly property int idleSeconds: parseInt(Quickshell.env("LUNARIA_LOCK_IDLE") || "300")
    property string pending: ""
    property string message: ""
    property bool failed: false
    property bool busy: false

    function lock() { if (!sessionLock.locked) { Popups.closeAll(); root.reset(); sessionLock.locked = true; } }
    function reset() { pam.abort(); pending = ""; message = ""; failed = false; busy = false; }

    Connections {
        target: Compositor
        function onLockRequested() { root.lock() }
    }

    IdleMonitor {
        enabled: root.idleSeconds > 0 && !sessionLock.locked
        timeout: root.idleSeconds
        respectInhibitors: true
        onIsIdleChanged: if (isIdle) root.lock()
    }

    function submit(password) {
        if (busy) return;
        busy = true; failed = false; message = "";
        pending = password;
        if (!pam.active) pam.start();
        else if (pam.responseRequired) { pam.respond(password); pending = ""; }
    }

    PamContext {
        id: pam
        configDirectory: Qt.resolvedUrl("pam").toString().replace("file://", "")
        config: "lunaria-lock"
        user: root.userName

        onPamMessage: {
            if (responseRequired && root.pending !== "") {
                respond(root.pending);
                root.pending = "";
            } else if (!responseRequired) {
                root.message = message;
            }
        }
        onCompleted: result => {
            root.busy = false;
            root.pending = "";
            if (result === PamResult.Success) {
                sessionLock.locked = false;
            } else {
                root.failed = true;
                root.message = result === PamResult.MaxTries ? qsTr("Too many attempts") : qsTr("Incorrect password");
            }
        }
        onError: error => {
            root.busy = false; root.pending = ""; root.failed = true;
            root.message = qsTr("Authentication error");
        }
    }

    WlSessionLock {
        id: sessionLock
        locked: false

        WlSessionLockSurface {
            id: surf
            color: "#0B1220"

            LockContent {
                id: content
                anchors.fill: parent
                wallpaper: Quickshell.env("LUNARIA_WALLPAPER")
                    ? "file://" + Quickshell.env("LUNARIA_WALLPAPER") : Paths.asset("wallpapers/default.png")
                now: Clock.date
                userName: root.userName
                avatarSource: "file://" + Paths.home + "/.face"
                batteryText: Battery.present ? Battery.percent + "%" : ""
                message: root.message
                busy: root.busy
                failed: root.failed
                onSubmit: pw => root.submit(pw)
                onEdited: root.failed = false
                onPowerClicked: Compositor.action("quit")
            }
            Connections {
                target: root
                function onFailedChanged() {
                    if (root.failed) { content.shake(); content.clear(); content.focusField(); }
                }
            }
        }
    }
}
