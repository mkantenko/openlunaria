pragma ComponentBehavior: Bound
import QtQuick

// Transient notification popups (Figma 1169:1937: a single card, same look as
// a centre card). `model` is any list/ObjectModel of notifications.
Column {
    id: root
    property var model: []
    signal dismissRequested(var n)

    width: 479
    spacing: 13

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
