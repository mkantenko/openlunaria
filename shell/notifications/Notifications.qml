import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

// Notification popups + notification centre. Data comes from the Notifs
// service (S0). Assumed Notifs API (adapter block below is the only place
// that touches it): `popups` (list of live popup notifications), `history`
// (tracked notifications, newest first), `dnd` (bool), `clearAll()`.
Scope {
    id: root

    // --- adapter to the Notifs service -----------------------------------
    readonly property var popupList: Notifs.popups
    readonly property var historyList: Notifs.history
    readonly property int historyCount: Notifs.history ? (Notifs.history.count ?? Notifs.history.length ?? Notifs.history.values?.length ?? 0) : 0
    readonly property bool dnd: Notifs.dnd
    readonly property int popupCount: Notifs.popups ? (Notifs.popups.count ?? Notifs.popups.length ?? Notifs.popups.values?.length ?? 0) : 0
    function clearAll() { Notifs.clearAll(); }
    // ----------------------------------------------------------------------

    property bool centerOpen: false
    function toggleCenter() { centerOpen = !centerOpen; }

    IpcHandler {
        target: "notifications"
        function toggle(): void { root.toggleCenter(); }
        function close(): void { root.centerOpen = false; }
    }

    Connections {
        target: Compositor
        ignoreUnknownSignals: true
        function onShellAction(name: string): void {
            if (name === "notifications.toggle")
                root.toggleCenter();
        }
    }

    // Popups: sized exactly to the visible cards (blur is clipped to the surface).
    PanelWindow {
        id: popupWin
        visible: root.popupCount > 0 && !root.dnd && !root.centerOpen
        anchors { right: true; bottom: true }
        margins { right: 8; bottom: 8 }
        implicitWidth: popups.width
        implicitHeight: Math.max(1, popups.height)
        color: "transparent"
        exclusionMode: ExclusionMode.Normal
        aboveWindows: true
        WlrLayershell.namespace: "lunaria-popup"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

        PopupsContent {
            id: popups
            model: root.popupList
            onDismissRequested: n => n.dismiss()
        }
    }

    PanelWindow {
        id: centerWin
        visible: root.centerOpen
        anchors { right: true; bottom: true }
        margins { right: 8; bottom: 8 }
        implicitWidth: center.implicitWidth
        implicitHeight: center.implicitHeight
        color: "transparent"
        exclusionMode: ExclusionMode.Normal
        aboveWindows: true
        WlrLayershell.namespace: "lunaria-popup"
        WlrLayershell.layer: WlrLayer.Top
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand

        CenterContent {
            id: center
            focus: true
            model: root.historyList
            count: root.historyCount
            onDismissRequested: n => n.dismiss()
            onClearAll: root.clearAll()
            onOpenSettings: {
                Quickshell.execDetached(["lunaria-app", "settings"]);
                root.centerOpen = false;
            }
            Keys.onEscapePressed: root.centerOpen = false
        }
    }
}
