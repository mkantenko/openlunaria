pragma ComponentBehavior: Bound
import QtQuick

// Minimize / maximize / close glyphs, drawn so no icon font is needed.
Row {
    id: root
    property bool showMinimize: true
    property bool showMaximize: true
    property color glyphColor: Theme.colors.text
    signal minimizeClicked
    signal maximizeClicked
    signal closeClicked

    spacing: 2

    component Cell: Rectangle {
        id: cell
        property bool isClose: false
        signal clicked
        default property alias glyph: holder.data
        width: 28
        height: 24
        radius: Theme.radius.small
        color: area.pressed ? (isClose ? Qt.darker(Theme.colors.danger, 1.1) : Theme.colors.divider)
            : area.containsMouse ? (isClose ? Theme.colors.danger : Theme.colors.surfaceAlt) : "transparent"
        Item { id: holder; anchors.centerIn: parent; width: 10; height: 10 }
        MouseArea { id: area; anchors.fill: parent; hoverEnabled: true; onClicked: cell.clicked() }
    }

    Cell {
        visible: root.showMinimize
        onClicked: root.minimizeClicked()
        Rectangle { anchors.centerIn: parent; width: 10; height: 1.5; color: root.glyphColor }
    }
    Cell {
        visible: root.showMaximize
        onClicked: root.maximizeClicked()
        Rectangle {
            anchors.centerIn: parent
            width: 9; height: 9
            color: "transparent"
            border.width: 1.5
            border.color: root.glyphColor
        }
    }
    Cell {
        id: closeCell
        isClose: true
        onClicked: root.closeClicked()
        Rectangle { anchors.centerIn: parent; width: 12; height: 1.5; rotation: 45; color: root.glyphColor }
        Rectangle { anchors.centerIn: parent; width: 12; height: 1.5; rotation: -45; color: root.glyphColor }
    }
}
