import QtQuick
import QtQuick.Effects

// White card (settings rows, content groups): radius 15, soft 1px-down shadow.
// `dark` gives the dark glass tile used in the control centre.
Rectangle {
    id: root
    default property alias content: inner.data
    property int padding: Theme.space.l
    property bool bordered: false
    property bool dark: false
    property bool shadowEnabled: !dark

    implicitWidth: inner.childrenRect.width + 2 * padding
    implicitHeight: inner.childrenRect.height + 2 * padding
    radius: dark ? Theme.radius.tile : Theme.radius.card
    color: dark ? Theme.colors.glassTile : Theme.colors.surface
    border.width: bordered || dark ? 1 : 0
    border.color: dark ? Theme.colors.glassTileStroke : Theme.colors.divider

    layer.enabled: root.shadowEnabled
    layer.effect: MultiEffect {
        shadowEnabled: true
        shadowColor: "#1C000000"
        shadowBlur: 0.3
        shadowVerticalOffset: 1
        shadowOpacity: 1
    }

    Item {
        id: inner
        anchors.fill: parent
        anchors.margins: root.padding
    }
}
