import QtQuick
import QtQuick.Window
import Lunaria.Ui

// Window chrome of the calculator (see Main.qml).
Item {
    id: root
    readonly property var win: Window.window
    Rectangle {
        anchors.fill: parent
        radius: 35
        color: Theme.colors.windowGlass

        DragHandler {
            target: null
            onActiveChanged: if (active && root.win) root.win.startSystemMove()
        }

        Rectangle {
            id: panel
            x: 5
            y: 5
            width: parent.width - 10
            height: parent.height - 10
            radius: 29
            color: "#F5F7FA"

            Item {
                id: titleBar
                x: 6
                y: 6
                width: parent.width - 12
                height: 48

                Rectangle {
                    y: -1
                    width: 51
                    height: 51
                    radius: 26
                    color: Theme.colors.surface
                }
                Text {
                    x: 121
                    anchors.verticalCenter: parent.verticalCenter
                    text: "Calculator"
                    font.family: Theme.font.family
                    font.pixelSize: 25
                    font.weight: Theme.font.weightStrong
                    color: Theme.colors.text
                }
                Rectangle {
                    anchors.right: parent.right
                    width: 104
                    height: 48
                    radius: 24
                    color: Theme.colors.surface
                    component Glyph: Item {
                        id: g
                        property string iconName
                        signal clicked
                        width: 24
                        height: 24
                        anchors.verticalCenter: parent.verticalCenter
                        LIcon { anchors.centerIn: parent; name: g.iconName; size: 24; color: Theme.colors.text }
                        MouseArea { anchors.fill: parent; anchors.margins: -8; onClicked: g.clicked() }
                    }
                    Glyph { x: 12; iconName: "window-minimize"; onClicked: if (root.win) root.win.showMinimized() }
                    Glyph { x: 68; iconName: "window-close"; onClicked: if (root.win) root.win.close() }
                }
            }

            Content {
                x: 6
                y: 62
                width: parent.width - 12
                height: 488
            }
        }
    }
}
