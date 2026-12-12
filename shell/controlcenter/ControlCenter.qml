import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Networking
import Quickshell.Bluetooth
import "../services"

// Control centre window wrapper. Toggled by Compositor.controlCenterToggle()
// (compositor Super+A, or emitted by the taskbar status area).
Scope {
    id: root
    property bool shown: false

    Connections {
        target: Compositor
        function onControlCenterToggle() { root.shown = !root.shown; }
        function onLauncherToggle() { root.shown = false; }
        function onPowerShow() { root.shown = false; }
        function onLockRequested() { root.shown = false; }
    }

    readonly property var wifiDevice: {
        const devs = Networking.devices.values;
        for (const d of devs) if (d.networks !== undefined) return d;
        return null;
    }
    readonly property string wifiLabel: {
        const d = wifiDevice;
        if (!d || !d.connected) return "Not connected";
        for (const n of d.networks.values) if (n.connected) return n.name;
        return "Connected";
    }
    readonly property var adapter: Bluetooth.defaultAdapter

    // Click-outside catcher: transparent, no blur rule (own namespace).
    PanelWindow {
        visible: root.shown
        anchors { top: true; bottom: true; left: true; right: true }
        color: "transparent"
        WlrLayershell.layer: WlrLayer.Top
        WlrLayershell.namespace: "lunaria-catcher"
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.AllButtons
            onPressed: root.shown = false
        }
    }

    PanelWindow {
        id: win
        visible: root.shown
        anchors { bottom: true; right: true }
        margins { bottom: 107; right: 15 }
        // Margins count from the screen edge, not from above the taskbar's reserved zone.
        exclusionMode: ExclusionMode.Ignore
        implicitWidth: card.implicitWidth
        implicitHeight: card.implicitHeight
        color: "transparent"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "lunaria-controlcenter"
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand

        ControlCenterContent {
            id: card
            anchors.fill: parent
            focus: true
            Keys.onEscapePressed: root.shown = false

            wifiAvailable: root.wifiDevice !== null
            wifiEnabled: Networking.wifiEnabled
            wifiLabel: root.wifiLabel
            btAvailable: root.adapter !== null
            btEnabled: root.adapter ? root.adapter.enabled : false
            dnd: Notifs.dnd
            brightnessAvailable: Brightness.available
            brightness: Brightness.fraction
            volume: Audio.volume
            muted: Audio.muted

            onWifiToggled: on => Networking.wifiEnabled = on
            onBtToggled: on => { if (root.adapter) root.adapter.enabled = on; }
            onDndToggled: on => Notifs.dnd = on
            onBrightnessMoved: v => Brightness.set(v)
            onVolumeMoved: v => Audio.setVolume(v)
            onMuteToggled: Audio.toggleMute()
        }
    }
}
