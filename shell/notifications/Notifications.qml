pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import "../services"

// Notification popups + notification centre. Data comes from the Notifs
// service (S0): `history`, `dnd`, `clearAll()` and the `popup(notification)`
// signal (already DND-filtered by Notifs). Toast popups are tracked locally
// here and auto-expire.
Scope {
    id: root

    // --- adapter to the Notifs service -----------------------------------
    readonly property var historyList: Notifs.history
    readonly property int historyCount: Notifs.count
    function clearAll() { Notifs.clearAll(); }
    // ----------------------------------------------------------------------

    // Local toast model, fed by Notifs.popup.
    property var popupList: []
    readonly property int popupCount: popupList.length
    function removePopup(n) { popupList = popupList.filter(p => p !== n); }

    Component {
        id: expiry
        Timer {
            id: t
            required property var notif
            running: true
            interval: t.notif.expireTimeout > 0 ? t.notif.expireTimeout : 5000
            onTriggered: { root.removePopup(t.notif); t.destroy(); }
        }
    }

    Connections {
        target: Notifs
        function onPopup(n): void {
            root.popupList = [n, ...root.popupList.filter(p => p !== n)];
            expiry.createObject(root, { notif: n });
        }
    }

    readonly property bool centerOpen: Popups.current === "notifications"
    function toggleCenter() { Popups.toggle("notifications"); }
    function closeCenter() { Popups.close("notifications"); }

    IpcHandler {
        target: "notifications"
        function toggle(): void { root.toggleCenter(); }
        function close(): void { root.closeCenter(); }
    }

    Connections {
        target: Compositor
        function onNotificationsToggle(): void { root.toggleCenter(); }
    }

    // Popups: sized exactly to the visible cards (blur is clipped to the surface).
    // Hidden while any shell popup is open so toasts never overlap one.
    PanelWindow {
        id: popupWin
        visible: root.popupCount > 0 && Popups.current === ""
        anchors { right: true; bottom: true }
        margins { right: 15; bottom: 13 }
        implicitWidth: popups.width
        implicitHeight: Math.max(1, popups.height)
        color: "transparent"
        exclusionMode: ExclusionMode.Normal
        aboveWindows: true
        WlrLayershell.namespace: "lunaria-notifications"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

        PopupsContent {
            id: popups
            model: root.popupList
            onDismissRequested: n => root.removePopup(n)
        }
    }

    PanelWindow {
        id: centerWin
        visible: root.centerOpen
        anchors { right: true; bottom: true }
        margins { right: 15; bottom: 13 }
        implicitWidth: center.implicitWidth
        implicitHeight: center.implicitHeight
        color: "transparent"
        exclusionMode: ExclusionMode.Normal
        aboveWindows: true
        WlrLayershell.namespace: "lunaria-notification-center"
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
                root.closeCenter();
            }
            Keys.onEscapePressed: root.closeCenter()
        }
    }
}
