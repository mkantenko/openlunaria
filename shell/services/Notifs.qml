pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Services.Notifications

// Notification server, history and Do Not Disturb.
// popups: live notifications to show as toasts; history: all tracked, newest first.
Singleton {
    id: root
    property bool dnd: false
    readonly property var history: server.trackedNotifications   // ObjectModel<Notification>
    readonly property int count: server.trackedNotifications.values.length
    // Fired for each new notification that should pop up (not when DND is on).
    signal popup(var notification)

    function dismiss(n) { n.dismiss(); }
    function clearAll() {
        const l = server.trackedNotifications.values.slice();
        for (const n of l) n.dismiss();
    }

    NotificationServer {
        id: server
        keepOnReload: true
        actionsSupported: true
        actionIconsSupported: true
        bodySupported: true
        bodyMarkupSupported: true
        bodyHyperlinksSupported: true
        bodyImagesSupported: true
        imageSupported: true
        persistenceSupported: true
        onNotification: n => {
            n.tracked = true;
            if (!root.dnd || n.urgency === NotificationUrgency.Critical) root.popup(n);
        }
    }
}
