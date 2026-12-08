import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import "../services"

// Power options window wrapper. Opens on the compositor's power.show action
// (Ctrl+Alt+Delete); a lunaria-dim layer darkens everything behind the card.
Scope {
    id: root
    property bool open: false

    function show() { content.reset(); open = true; }
    function hide() { open = false; }

    Connections {
        target: Compositor
        function onPowerShow() { root.show(); }
        function onLauncherToggle() { root.hide(); }
        function onLockRequested() { root.hide(); }
    }

    function run(action) {
        hide();
        switch (action) {
        case "shutdown": poweroff.running = true; break;
        case "restart": reboot.running = true; break;
        case "logout": Compositor.action("quit"); break;
        case "lock": lockDelay.restart(); break;
        }
    }

    Process { id: poweroff; command: ["systemctl", "poweroff"] }
    Process { id: reboot; command: ["systemctl", "reboot"] }
    // Let the dialog surfaces unmap before the lock screen takes over.
    Timer { id: lockDelay; interval: 150; onTriggered: Compositor.lockRequested() }

    PanelWindow {
        visible: root.open
        color: "#8C000000"
        anchors { top: true; bottom: true; left: true; right: true }
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.namespace: "lunaria-dim"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
        MouseArea { anchors.fill: parent; onClicked: root.hide() }
    }

    PanelWindow {
        visible: root.open
        color: "transparent"
        implicitWidth: content.implicitWidth
        implicitHeight: content.implicitHeight
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.namespace: "lunaria-popup"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

        PowerContent {
            id: content
            anchors.fill: parent
            onChosen: action => root.run(action)
            onDismissed: root.hide()
        }
    }
}
