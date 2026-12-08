pragma ComponentBehavior: Bound
import QtQuick
import Lunaria.Ui

// Alt+Tab switcher (Figma 680:9): a row of live window previews, the selected one ringed in
// blue, each with a dark glass app pill hanging off its bottom edge. The screen dim is drawn
// by the window wrapper. Content only (previewable). The wrapper supplies live thumbnails
// through `thumbnail`.
Item {
    id: root

    // [{ title, appName, iconUrl }]
    property var entries: []
    property int currentIndex: 0
    // Width the whole row may occupy; tiles shrink to fit.
    property int availableWidth: 1920
    // Component whose root is an Item with a `source` property (the toplevel to draw).
    property Component thumbnail: null

    signal picked(int index)

    readonly property int _pad: 8          // room for the 5px selection ring
    readonly property int _gap: 40
    readonly property int _baseW: 775
    readonly property int _baseH: 470
    readonly property int _pillH: 48
    readonly property int _count: Math.max(1, entries.length)
    readonly property real _scale: Math.min(1,
        (availableWidth - 2 * _pad - (_count - 1) * _gap) / (_count * _baseW))
    readonly property int tileW: Math.round(_baseW * _scale)
    readonly property int tileH: Math.round(_baseH * _scale)

    implicitWidth: row.implicitWidth + 2 * _pad
    implicitHeight: tileH + _pillH - 2 + 2 * _pad

    Row {
        id: row
        x: root._pad
        y: root._pad
        spacing: root._gap

        Repeater {
            model: root.entries
            delegate: Item {
                id: tile
                required property var modelData
                required property int index
                readonly property bool selected: index === root.currentIndex
                width: root.tileW
                height: root.tileH + root._pillH - 2

                Item {
                    id: shot
                    width: root.tileW
                    height: root.tileH

                    Rectangle {
                        anchors.fill: parent
                        radius: Theme.radius.window
                        color: Theme.colors.windowGlass
                        Image {
                            anchors.centerIn: parent
                            width: Math.min(96, parent.height * 0.4)
                            height: width
                            source: tile.modelData.iconUrl
                            sourceSize: Qt.size(128, 128)
                            fillMode: Image.PreserveAspectFit
                            asynchronous: true
                        }
                    }
                    Loader {
                        anchors.fill: parent
                        sourceComponent: root.thumbnail
                        onLoaded: item.source = Qt.binding(() => tile.modelData.source)
                    }
                    // Selection ring, drawn outside the window.
                    Rectangle {
                        anchors.fill: parent
                        anchors.margins: -5
                        radius: Theme.radius.window - 3
                        color: "transparent"
                        border.width: 5
                        border.color: "#017FFE"
                        visible: tile.selected
                    }
                    MouseArea {
                        anchors.fill: parent
                        onClicked: root.picked(tile.index)
                    }
                }

                // App pill straddling the window's bottom edge.
                Rectangle {
                    id: pill
                    anchors.horizontalCenter: shot.horizontalCenter
                    y: shot.height - 2
                    width: Math.min(shot.width, pillRow.implicitWidth + 20)
                    height: root._pillH
                    radius: Theme.radius.tile
                    color: Theme.colors.glassDark
                    border.width: 1
                    border.color: Theme.colors.glassStroke

                    Row {
                        id: pillRow
                        anchors.centerIn: parent
                        spacing: 7
                        Image {
                            id: icon
                            anchors.verticalCenter: parent.verticalCenter
                            width: 38; height: 38
                            source: tile.modelData.iconUrl
                            sourceSize: Qt.size(76, 76)
                            fillMode: Image.PreserveAspectFit
                            asynchronous: true
                        }
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            width: Math.min(implicitWidth, shot.width - 20 - 38 - 7)
                            text: tile.modelData.appName
                            elide: Text.ElideRight
                            color: Theme.colors.onDark
                            font.family: Theme.font.family
                            font.pixelSize: 22
                            font.weight: Theme.font.weightStrong
                        }
                    }
                }
            }
        }
    }
}
