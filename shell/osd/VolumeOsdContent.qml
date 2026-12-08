import QtQuick
import Lunaria.Ui

// Volume OSD pill (Figma "Volume OSD" 1217:84): 352x77, radius 26, 32px speaker icon,
// 214x12 track with gradient fill, SemiBold 21 percentage.
Rectangle {
    id: root
    property real volume: 0.5
    property bool muted: false

    implicitWidth: 352
    implicitHeight: 77
    radius: 26
    color: Theme.colors.glassDark
    border.width: 1.4
    border.color: Theme.colors.glassStroke

    LIcon {
        id: ic
        x: 24
        anchors.verticalCenter: parent.verticalCenter
        readonly property bool silent: root.muted || root.volume <= 0
        name: silent ? "" : root.volume < 0.34 ? "gravity-ui-volume-low-fill" : "gravity-ui-volume-fill"
        source: silent ? Qt.resolvedUrl("../controlcenter/icons/volume-mute.svg") : ""
        size: 32
        color: Theme.colors.onDark
    }
    Rectangle {
        x: 71
        y: 33
        width: 214
        height: 12
        radius: 66
        color: Theme.colors.glassTrack
        Rectangle {
            width: root.muted ? 0 : Math.min(1, root.volume) * parent.width
            height: parent.height
            radius: 66
            gradient: Gradient {
                GradientStop { position: 0; color: Theme.colors.accentTop }
                GradientStop { position: 1; color: Theme.colors.accentBottom }
            }
            Behavior on width { NumberAnimation { duration: Theme.motion.fast; easing.type: Theme.motion.easing } }
        }
    }
    Text {
        x: 300
        anchors.verticalCenter: parent.verticalCenter
        text: root.muted ? "0" : Math.round(root.volume * 100)
        color: Theme.colors.onDark
        font.family: Theme.font.family
        font.pixelSize: Theme.font.sizeM
        font.weight: Theme.font.weightStrong
    }
}
