import QtQuick
import QtQuick.Effects

// Icon image. UI icons in assets/icons/ui/*.svg are single-colour black: set `color`
// to tint them (e.g. Theme.colors.text, Theme.colors.onDark). A transparent `color`
// leaves the image untouched (use that for coloured app-icon PNGs).
// `name` is a shortcut for assets/icons/ui/<name>.svg (e.g. "material-symbols-wifi-rounded").
Item {
    id: root
    property url source
    property string name
    readonly property url _src: source.toString() !== "" ? source : name !== "" ? Theme.icon(name) : ""
    property int size: 22
    property color color: "transparent"

    implicitWidth: size
    implicitHeight: size

    Image {
        id: img
        anchors.fill: parent
        source: root._src
        sourceSize: Qt.size(root.size * 2, root.size * 2)
        fillMode: Image.PreserveAspectFit
        smooth: true
        mipmap: true
        visible: root.color.a === 0
    }
    // The SVGs are black: brightness 1 lifts them to white, colorization then paints the tint.
    MultiEffect {
        anchors.fill: parent
        source: img
        visible: root.color.a > 0
        brightness: 1.0
        colorization: 1.0
        colorizationColor: root.color
    }
}
