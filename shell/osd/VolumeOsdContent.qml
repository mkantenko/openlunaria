import QtQuick
import Lunaria.Ui

// Volume pop-up pill (Figma "Volume", node 136:205).
Rectangle {
    id: root
    property real volume: 0.5
    property bool muted: false

    implicitWidth: 300
    implicitHeight: 56
    radius: Theme.radius.window
    color: "#E6162636"
    border.width: 1
    border.color: Qt.rgba(1, 1, 1, 0.08)

    LIcon {
        id: ic
        x: 18
        anchors.verticalCenter: parent.verticalCenter
        source: root.muted || root.volume <= 0 ? Qt.resolvedUrl("../controlcenter/icons/volume-mute.svg")
                                               : Qt.resolvedUrl("../controlcenter/icons/volume.svg")
        size: 22
    }
    Rectangle {
        id: track
        anchors.left: ic.right
        anchors.leftMargin: 14
        anchors.right: pct.left
        anchors.rightMargin: 14
        anchors.verticalCenter: parent.verticalCenter
        height: 8
        radius: 4
        color: "#00172D"
        Rectangle {
            width: root.muted ? 0 : Math.min(1, root.volume) * parent.width
            height: parent.height
            radius: 4
            color: "#5594FF"
            Behavior on width { NumberAnimation { duration: Theme.motion.fast; easing.type: Theme.motion.easing } }
        }
    }
    Text {
        id: pct
        anchors.right: parent.right
        anchors.rightMargin: 18
        anchors.verticalCenter: parent.verticalCenter
        width: 36
        horizontalAlignment: Text.AlignRight
        text: root.muted ? "0" : Math.round(root.volume * 100)
        color: "#FFFFFF"
        font.family: Theme.font.family
        font.pixelSize: Theme.font.sizeM
        font.weight: Font.DemiBold
    }
}
