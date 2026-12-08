pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Window

// Frameless app window chrome. Usage:
//   ApplicationWindow { flags: Qt.FramelessWindowHint; color: "transparent"
//     AppWindowFrame { anchors.fill: parent; title: "X"; sidebar: Item {...}; content: Item {...} } }
Item {
    id: root
    property string title
    property Component sidebar
    property Component content
    property bool showSidebar: sidebar !== null
    property int sidebarWidth: 200
    property alias titleBarExtras: extras.data   // items placed left of the window controls
    property color bodyColor: Theme.colors.surface
    property bool resizable: true
    readonly property var win: Window.window
    readonly property bool maximized: win && win.visibility === Window.Maximized
    readonly property int edge: 6

    Rectangle {
        id: frame
        anchors.fill: parent
        radius: root.maximized ? 0 : Theme.radius.window
        color: root.bodyColor
        clip: true
        border.width: 1
        border.color: Theme.colors.divider

        Rectangle {
            id: side
            visible: root.showSidebar
            width: visible ? root.sidebarWidth : 0
            anchors.top: parent.top
            anchors.bottom: parent.bottom
            radius: frame.radius
            color: Theme.colors.sidebarBg
            Rectangle {   // square off the right-hand corners
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.bottom: parent.bottom
                width: parent.radius
                color: parent.color
            }
            Loader { anchors.fill: parent; anchors.topMargin: 44; sourceComponent: root.sidebar }
        }
        Rectangle {
            visible: root.showSidebar
            x: side.width
            width: 1
            height: parent.height
            color: Theme.colors.divider
        }
        Loader {
            id: contentLoader
            anchors.left: side.right
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.bottom: parent.bottom
            anchors.topMargin: 44
            sourceComponent: root.content
        }

        // title bar
        Item {
            id: titleBar
            anchors.left: parent.left
            anchors.right: parent.right
            height: 44
            DragHandler {
                target: null
                onActiveChanged: if (active && root.win) root.win.startSystemMove()
            }
            TapHandler {
                acceptedButtons: Qt.LeftButton
                onDoubleTapped: root.toggleMaximize()
            }
            Text {
                anchors.centerIn: parent
                text: root.title
                font.family: Theme.font.family
                font.pixelSize: Theme.font.sizeS
                font.weight: Font.Medium
                color: Theme.colors.text
            }
            Row {
                id: extras
                anchors.right: controls.left
                anchors.rightMargin: Theme.space.m
                anchors.verticalCenter: parent.verticalCenter
                spacing: Theme.space.s
            }
            LWindowControls {
                id: controls
                anchors.right: parent.right
                anchors.rightMargin: Theme.space.m
                anchors.verticalCenter: parent.verticalCenter
                showMaximize: root.resizable
                onMinimizeClicked: if (root.win) root.win.showMinimized()
                onMaximizeClicked: root.toggleMaximize()
                onCloseClicked: if (root.win) root.win.close()
            }
        }
    }

    function toggleMaximize() {
        if (!win || !resizable) return
        if (maximized) win.showNormal(); else win.showMaximized()
    }

    // edge/corner resize handles
    component Grip: MouseArea {
        property int edges
        property alias shape: self.cursorShape
        id: self
        enabled: root.resizable && !root.maximized
        hoverEnabled: true
        onPressed: if (root.win) root.win.startSystemResize(edges)
    }
    Grip { edges: Qt.LeftEdge; shape: Qt.SizeHorCursor; x: 0; y: root.edge; width: root.edge; height: root.height - 2 * root.edge }
    Grip { edges: Qt.RightEdge; shape: Qt.SizeHorCursor; x: root.width - root.edge; y: root.edge; width: root.edge; height: root.height - 2 * root.edge }
    Grip { edges: Qt.TopEdge; shape: Qt.SizeVerCursor; x: root.edge; y: 0; width: root.width - 2 * root.edge; height: root.edge }
    Grip { edges: Qt.BottomEdge; shape: Qt.SizeVerCursor; x: root.edge; y: root.height - root.edge; width: root.width - 2 * root.edge; height: root.edge }
    Grip { edges: Qt.LeftEdge | Qt.TopEdge; shape: Qt.SizeFDiagCursor; x: 0; y: 0; width: root.edge; height: root.edge }
    Grip { edges: Qt.RightEdge | Qt.BottomEdge; shape: Qt.SizeFDiagCursor; x: root.width - root.edge; y: root.height - root.edge; width: root.edge; height: root.edge }
    Grip { edges: Qt.RightEdge | Qt.TopEdge; shape: Qt.SizeBDiagCursor; x: root.width - root.edge; y: 0; width: root.edge; height: root.edge }
    Grip { edges: Qt.LeftEdge | Qt.BottomEdge; shape: Qt.SizeBDiagCursor; x: 0; y: root.height - root.edge; width: root.edge; height: root.edge }
}
