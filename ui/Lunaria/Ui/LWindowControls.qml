pragma ComponentBehavior: Bound
import QtQuick

// Minimise / maximise / close in a white pill (Figma title bar "right" group, 146x44 for
// three 22px icons with 29px gaps and 11px padding).
Rectangle {
    id: root
    property bool showMinimize: true
    property bool showMaximize: true
    property color glyphColor: Theme.colors.text
    signal minimizeClicked
    signal maximizeClicked
    signal closeClicked

    readonly property int _n: 1 + (showMinimize ? 1 : 0) + (showMaximize ? 1 : 0)
    implicitHeight: Theme.size.titlePill
    implicitWidth: 2 * 11 + _n * Theme.size.iconSm + (_n - 1) * 29
    width: implicitWidth
    height: implicitHeight
    radius: height / 2
    color: Theme.colors.surface

    component Cell: Item {
        id: cell
        property string iconName
        property bool isClose: false
        signal clicked
        width: Theme.size.iconSm
        height: Theme.size.iconSm
        Rectangle {
            anchors.centerIn: parent
            width: cell.width + 14
            height: width
            radius: width / 2
            color: area.pressed ? (cell.isClose ? Qt.darker(Theme.colors.danger, 1.1) : Theme.colors.divider)
                : area.containsMouse ? (cell.isClose ? Theme.colors.danger : Theme.colors.surfaceAlt) : "transparent"
        }
        LIcon {
            anchors.centerIn: parent
            name: cell.iconName
            size: Theme.size.iconSm
            color: area.containsMouse && cell.isClose ? Theme.colors.accentText : root.glyphColor
        }
        MouseArea { id: area; anchors.fill: parent; anchors.margins: -7; hoverEnabled: true; onClicked: cell.clicked() }
    }

    Row {
        anchors.centerIn: parent
        spacing: 29
        Cell { visible: root.showMinimize; iconName: "window-minimize"; onClicked: root.minimizeClicked() }
        Cell { visible: root.showMaximize; iconName: "window-maximize"; onClicked: root.maximizeClicked() }
        Cell { isClose: true; iconName: "window-close"; onClicked: root.closeClicked() }
    }
}
