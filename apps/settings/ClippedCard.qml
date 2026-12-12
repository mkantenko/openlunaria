pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Effects
import Lunaria.Ui

// White card whose content is clipped to the rounded corners (QML's own clip is rectangular).
Item {
    id: root
    property real radius: 17
    default property alias content: inner.data

    Rectangle {
        anchors.fill: parent
        radius: root.radius
        color: Theme.colors.surface
        layer.enabled: true
        layer.effect: MultiEffect {
            shadowEnabled: true
            shadowColor: "#1C000000"
            shadowBlur: 0.3
            shadowVerticalOffset: 1
            shadowOpacity: 1
        }
    }
    Item {
        id: inner
        anchors.fill: parent
        layer.enabled: true
        layer.effect: MultiEffect {
            maskEnabled: true
            maskSource: mask
        }
    }
    Item {
        id: mask
        anchors.fill: parent
        visible: false
        layer.enabled: true
        Rectangle { anchors.fill: parent; radius: root.radius }
    }
}
