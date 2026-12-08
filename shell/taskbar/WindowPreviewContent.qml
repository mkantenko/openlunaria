pragma ComponentBehavior: Bound
import QtQuick
import Lunaria.Ui

// Hover card above a taskbar icon (Figma 729:599, frame 2106668070): dark glass,
// radius 20, one 248x162 live thumbnail per window, title row with a close button.
// `windows` is a list of { title, source } where source is the object handed to the
// live view delegate (a Toplevel in the shell). The live view itself is injected
// through `thumbnail` so this stays previewable.
Rectangle {
    id: root
    property string name: ""
    property url icon
    property var windows: []
    property Component thumbnail: Component {
        Rectangle { color: Theme.colors.surfaceAlt }   // placeholder when no live view
    }
    signal windowClicked(var window)
    signal windowCloseClicked(var window)
    signal hoverChanged(bool hovered)

    readonly property int thumbW: 248
    readonly property int thumbH: 162

    implicitWidth: row.implicitWidth + 2 * 13
    implicitHeight: 13 + thumbH + 8 + 25 + 12
    radius: 20
    color: Theme.colors.glassDark
    border.width: 1
    border.color: Theme.colors.glassStroke

    HoverHandler { onHoveredChanged: root.hoverChanged(hovered) }

    Row {
        id: row
        x: 13; y: 13
        spacing: 13
        Repeater {
            model: root.windows
            delegate: Column {
                id: col
                required property var modelData
                spacing: 8
                Item {
                    width: root.thumbW; height: root.thumbH
                    Loader {
                        id: thumbLoader
                        anchors.fill: parent
                        anchors.margins: 15   // the capture sits inset in the 248x162 plate (Figma 729:599)
                        sourceComponent: root.thumbnail
                        onLoaded: if (item && "captureSource" in item) item.captureSource = col.modelData.source
                    }
                    MouseArea { anchors.fill: parent; onClicked: root.windowClicked(col.modelData) }
                }
                Item {
                    width: root.thumbW; height: 25
                    Text {
                        anchors.left: parent.left
                        anchors.leftMargin: 5
                        anchors.right: closeBtn.left
                        anchors.rightMargin: 12
                        anchors.verticalCenter: parent.verticalCenter
                        text: col.modelData.title || root.name
                        elide: Text.ElideRight
                        color: Theme.colors.onDark
                        font.family: Theme.font.family
                        font.pixelSize: 19
                        font.weight: Theme.font.weightRegular
                    }
                    Item {
                        id: closeBtn
                        anchors.right: parent.right
                        anchors.rightMargin: 5
                        anchors.verticalCenter: parent.verticalCenter
                        width: 24; height: 24
                        Rectangle {
                            anchors.fill: parent; radius: 12
                            color: Qt.rgba(1, 1, 1, closeMouse.pressed ? 0.24 : closeMouse.containsMouse ? 0.14 : 0)
                        }
                        LIcon { anchors.centerIn: parent; size: 24; name: "lucide-x"; color: Theme.colors.onDark }
                        MouseArea {
                            id: closeMouse
                            anchors.fill: parent; hoverEnabled: true
                            onClicked: root.windowCloseClicked(col.modelData)
                        }
                    }
                }
            }
        }
    }
}
