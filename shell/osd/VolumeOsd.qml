import QtQuick
import Quickshell
import Quickshell.Wayland
import "../services"

// Volume OSD window: shown briefly on sink volume/mute change, bottom centre above the taskbar.
Scope {
    id: root
    property bool shown: false
    property bool primed: false   // ignore the initial values reported at startup

    Connections {
        target: Audio
        function onChanged() {
            if (!root.primed) return;
            root.shown = true;
            hide.restart();
        }
    }
    Timer { interval: 1500; running: true; onTriggered: root.primed = true }
    Timer { id: hide; interval: 1800; onTriggered: root.shown = false }

    PanelWindow {
        visible: root.shown
        anchors { bottom: true }
        margins { bottom: 111 }
        // Without this the OSD reserves its own height and pushes other bottom popups up.
        exclusionMode: ExclusionMode.Ignore
        implicitWidth: osd.implicitWidth
        implicitHeight: osd.implicitHeight
        color: "transparent"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "lunaria-osd"
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
        mask: Region {}   // never intercept input

        VolumeOsdContent {
            id: osd
            anchors.fill: parent
            volume: Audio.volume
            muted: Audio.muted
        }
    }
}
