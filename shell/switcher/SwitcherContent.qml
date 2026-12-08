pragma ComponentBehavior: Bound
import QtQuick
import Lunaria.Ui

// Alt+Tab switcher card: a row of window thumbnails with an app label under each.
// Content only (previewable). The window wrapper supplies live thumbnails through `thumbnail`.
Rectangle {
    id: root

    // [{ title, appName, iconUrl }]
    property var entries: []
    property int currentIndex: 0
    // Width the whole card may occupy; tiles shrink to fit.
    property int availableWidth: 1920
    // Component whose root is an Item with a `source` property (the toplevel to draw).
    property Component thumbnail: null

    signal picked(int index)

    readonly property int _pad: Theme.space.xl
    readonly property int _gap: Theme.space.xl
    readonly property int _baseW: 460
    readonly property int _baseH: 290
    readonly property int _labelH: 36
    readonly property int _count: Math.max(1, entries.length)
    readonly property real _scale: Math.min(1,
        (availableWidth - 2 * _pad - (_count - 1) * _gap) / (_count * _baseW))
    readonly property int tileW: Math.round(_baseW * _scale)
    readonly property int tileH: Math.round(_baseH * _scale)

    implicitWidth: row.implicitWidth + 2 * _pad
    implicitHeight: tileH + Theme.space.m + _labelH + 2 * _pad
    radius: 24
    // Dark translucent panel; the compositor blurs what is behind it.
    color: "#B8161E28"
    border.width: 1
    border.color: "#26FFFFFF"

    Row {
        id: row
        x: root._pad
        y: root._pad
        spacing: root._gap

        Repeater {
            model: root.entries
            delegate: Column {
                id: tile
                required property var modelData
                required property int index
                readonly property bool selected: index === root.currentIndex
                spacing: Theme.space.m

                Item {
                    width: root.tileW
                    height: root.tileH

                    Rectangle {
                        anchors.fill: parent
                        radius: Theme.radius.card
                        color: Theme.colors.surface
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
                        anchors.margins: 2
                        sourceComponent: root.thumbnail
                        onLoaded: item.source = Qt.binding(() => tile.modelData.source)
                    }
                    // Selection ring.
                    Rectangle {
                        anchors.fill: parent
                        anchors.margins: -3
                        radius: Theme.radius.card + 3
                        color: "transparent"
                        border.width: 3
                        border.color: Theme.colors.accent
                        visible: tile.selected
                    }
                    MouseArea {
                        anchors.fill: parent
                        onClicked: root.picked(tile.index)
                    }
                }

                Item {
                    width: root.tileW
                    height: root._labelH
                    Rectangle {
                        anchors.centerIn: parent
                        width: Math.min(parent.width, label.implicitWidth + icon.width + 3 * Theme.space.m)
                        height: parent.height
                        radius: height / 2
                        color: tile.selected ? "#E61B2530" : "#99161E28"
                        Image {
                            id: icon
                            x: Theme.space.m
                            anchors.verticalCenter: parent.verticalCenter
                            width: 20
                            height: 20
                            source: tile.modelData.iconUrl
                            sourceSize: Qt.size(40, 40)
                            asynchronous: true
                        }
                        Text {
                            id: label
                            anchors.left: icon.right
                            anchors.leftMargin: Theme.space.s
                            anchors.right: parent.right
                            anchors.rightMargin: Theme.space.m
                            anchors.verticalCenter: parent.verticalCenter
                            text: tile.modelData.appName
                            elide: Text.ElideRight
                            color: "#FFFFFF"
                            font.family: Theme.font.family
                            font.pixelSize: Theme.font.sizeM
                            font.weight: Font.Medium
                        }
                    }
                }
            }
        }
    }
}
