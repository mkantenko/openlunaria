pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// IPC client for the lunaria-comp socket ($LUNARIA_SOCKET).
Singleton {
    id: root

    property int layoutIndex: 0
    property var layoutNames: ["us", "ua"]
    property var layoutShorts: ["EN", "UK"]
    readonly property string layoutShort: layoutShorts[layoutIndex] ?? ""
    readonly property bool connected: sock.connected

    // Emitted for every {"event":"shell","name":...}; name is e.g. "launcher.toggle".
    signal shellAction(string name)
    signal launcherToggle()
    signal switcherNext()
    signal switcherPrev()
    signal switcherCommit()
    signal switcherCancel()
    signal notificationsToggle()
    signal controlCenterToggle()
    signal powerShow()
    signal lockRequested()

    property var _pending: []   // queued lines until connected

    function send(obj) {
        const line = JSON.stringify(obj) + "\n";
        if (sock.connected) { sock.write(line); sock.flush(); }
        else root._pending.push(line);
    }
    function action(name) { send({ cmd: "action", name: name }); }
    function layoutNext() { send({ cmd: "layout_next" }); }
    function layoutSet(i) { send({ cmd: "layout_set", index: i }); }

    function _dispatch(name) {
        shellAction(name);
        switch (name) {
        case "launcher.toggle": launcherToggle(); break;
        case "switcher.next": switcherNext(); break;
        case "switcher.prev": switcherPrev(); break;
        case "switcher.commit": switcherCommit(); break;
        case "switcher.cancel": switcherCancel(); break;
        case "notifications.toggle": notificationsToggle(); break;
        case "controlcenter.toggle": controlCenterToggle(); break;
        case "power.show": powerShow(); break;
        case "lock": lockRequested(); break;
        }
    }

    function _onLine(line) {
        if (!line) return;
        let m;
        try { m = JSON.parse(line); } catch (e) { return; }
        if (m.event === "layout") layoutIndex = m.index;
        else if (m.event === "shell") _dispatch(m.name);
        else if (m.ok === true && m.names) {
            layoutIndex = m.index;
            layoutNames = m.names;
            layoutShorts = m.short ?? m.names;
        }
    }

    Socket {
        id: sock
        path: Quickshell.env("LUNARIA_SOCKET") || ""
        connected: path !== ""
        parser: SplitParser { onRead: data => root._onLine(data) }
        onConnectedChanged: {
            if (connected) {
                write(JSON.stringify({ cmd: "subscribe" }) + "\n");
                write(JSON.stringify({ cmd: "layout_get" }) + "\n");
                for (const l of root._pending) write(l);
                root._pending = [];
                flush();
            }
        }
    }

    // Reconnect if the compositor socket drops (e.g. compositor restarted the shell race).
    Timer {
        interval: 2000; repeat: true
        running: sock.path !== "" && !sock.connected
        onTriggered: sock.connected = true
    }
}
