pragma ComponentBehavior: Bound
import QtQuick
import Lunaria.Ui

// Transient notification popups (Figma "Notification": single dark card above
// the taskbar). `model` is any list/ObjectModel of notifications.
Column {
    id: root
    property var model: []
    signal dismissRequested(var n)

    width: 400
    spacing: Theme.space.s

    Repeater {
        model: root.model
        delegate: NotificationCard {
            required property var modelData
            width: root.width
            n: modelData
            floating: true
            onDismissed: root.dismissRequested(modelData)
        }
    }
}
