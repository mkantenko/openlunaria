import QtQuick
import QtQuick.Effects

// Image icon; set `color` to a non-transparent value to tint a monochrome icon.
Item {
    id: root
    property url source
    property int size: 20
    property color color: "transparent"

    implicitWidth: size
    implicitHeight: size

    Image {
        id: img
        anchors.fill: parent
        source: root.source
        sourceSize: Qt.size(root.size * 2, root.size * 2)
        fillMode: Image.PreserveAspectFit
        smooth: true
        opacity: root.color.a === 0 ? 1 : 0
    }
    MultiEffect {
        anchors.fill: parent
        source: img
        visible: root.color.a > 0
        colorization: 1.0
        colorizationColor: root.color
    }
}
