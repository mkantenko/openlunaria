pragma ComponentBehavior: Bound
import QtQuick
import Lunaria.Ui

// Hover card above a taskbar icon. `windows` is a list of { title, source } where
// source is the object handed to the live view delegate (a Toplevel in the shell).
// The live view itself is injected through `thumbnail` so this stays previewable.
Rectangle {
    id: root
    property string name: ""
    property url icon
    property var windows: []
    property Component thumbnail: Component {
        Rectangle { color: Theme.colors.surfaceAlt }   // placeholder when no live view
    }
    signal windowClicked(var window)
    signal hoverChanged(bool hovered)

    readonly property int thumbW: 220
    readonly property int thumbH: 138

    implicitWidth: row.implicitWidth + 2 * Theme.space.m
    implicitHeight: row.implicitHeight + 2 * Theme.space.m
    radius: Theme.radius.card
    color: Qt.rgba(Theme.colors.panelBg.r, Theme.colors.panelBg.g, Theme.colors.panelBg.b, 0.88)

    HoverHandler { onHoveredChanged: root.hoverChanged(hovered) }

    Row {
        id: row
        anchors.centerIn: parent
        spacing: Theme.space.m
        Repeater {
            model: root.windows
            delegate: Column {
                id: col
                required property var modelData
                spacing: Theme.space.s
                Row {
                    spacing: Theme.space.s
                    Image {
                        width: 16; height: 16
                        source: root.icon
                        sourceSize: Qt.size(32, 32)
                        anchors.verticalCenter: parent.verticalCenter
                    }
                    Text {
                        width: root.thumbW - 24
                        anchors.verticalCenter: parent.verticalCenter
                        text: col.modelData.title || root.name
                        elide: Text.ElideRight
                        color: Theme.colors.text
                        font.family: Theme.font.family
                        font.pixelSize: Theme.font.sizeS
                    }
                }
                Item {
                    width: root.thumbW; height: root.thumbH
                    Loader {
                        id: thumbLoader
                        anchors.fill: parent
                        sourceComponent: root.thumbnail
                        onLoaded: if (item && "captureSource" in item) item.captureSource = col.modelData.source
                    }
                    Rectangle {
                        anchors.fill: parent; color: "transparent"; radius: Theme.radius.small
                        border.width: 1; border.color: Theme.colors.divider
                    }
                    MouseArea { anchors.fill: parent; onClicked: root.windowClicked(col.modelData) }
                }
            }
        }
    }
}
