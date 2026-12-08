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
    property int sidebarWidth: Theme.size.sidebarWidth
    property alias titleBarExtras: extras.data   // icons placed in a white pill left of the window controls
    property alias titleBarLeading: leading.data // icons in a white pill at the left (e.g. back/forward)
    property color bodyColor: Theme.colors.panelBg
    property bool resizable: true
    readonly property var win: Window.window
    readonly property bool maximized: win && win.visibility === Window.Maximized
    readonly property int edge: 6

    Rectangle {
        id: frame
        anchors.fill: parent
        radius: root.maximized ? 0 : Theme.radius.window
        color: Theme.colors.windowGlass
        clip: false

        // dragging anywhere on the glass frame / empty chrome moves the window
        DragHandler {
            target: null
            onActiveChanged: if (active && root.win) root.win.startSystemMove()
        }

        Rectangle {
            id: side
            visible: root.showSidebar
            x: Theme.space.framePad
            y: Theme.space.framePad
            width: visible ? root.sidebarWidth : 0
            height: parent.height - 2 * Theme.space.framePad
            radius: Theme.radius.panel
            color: Theme.colors.sidebarBg
            Loader {
                anchors.fill: parent
                anchors.margins: Theme.space.sidebarPad
                sourceComponent: root.sidebar
            }
        }
        Rectangle {
            id: panel
            x: root.showSidebar ? side.x + side.width + Theme.space.framePad : Theme.space.framePad
            y: Theme.space.framePad
            width: parent.width - x - Theme.space.framePad
            height: parent.height - 2 * Theme.space.framePad
            radius: Theme.radius.content
            color: root.bodyColor
            clip: true

            Loader {
                id: contentLoader
                anchors.fill: parent
                anchors.topMargin: Theme.space.framePad + Theme.size.titleBar + Theme.space.framePad
                sourceComponent: root.content
            }

            // title bar: [leading pill] title ............ [extras pill] [window controls]
            Item {
                id: titleBar
                x: Theme.space.framePad
                y: Theme.space.framePad
                width: parent.width - 2 * Theme.space.framePad
                height: Theme.size.titleBar
                TapHandler {
                    acceptedButtons: Qt.LeftButton
                    onDoubleTapped: root.toggleMaximize()
                }
                Rectangle {
                    id: leadingPill
                    visible: leading.children.length > 0
                    height: Theme.size.titlePill
                    width: leading.implicitWidth + 22
                    radius: height / 2
                    color: Theme.colors.surface
                    Row {
                        id: leading
                        anchors.centerIn: parent
                        spacing: 29
                    }
                }
                Text {
                    // left-aligned after the leading pill (Files) or centred (Settings)
                    x: leadingPill.visible ? leadingPill.width + 82
                        : Math.max(0, (parent.width - width) / 2)
                    anchors.verticalCenter: parent.verticalCenter
                    text: root.title
                    font.family: Theme.font.family
                    font.pixelSize: Theme.font.sizeL
                    font.weight: Theme.font.weightStrong
                    color: Theme.colors.text
                }
                LWindowControls {
                    id: controls
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    showMaximize: root.resizable
                    onMinimizeClicked: if (root.win) root.win.showMinimized()
                    onMaximizeClicked: root.toggleMaximize()
                    onCloseClicked: if (root.win) root.win.close()
                }
                Rectangle {
                    id: extrasPill
                    visible: extras.children.length > 0
                    anchors.right: controls.left
                    anchors.rightMargin: 23
                    height: Theme.size.titlePill
                    width: extras.implicitWidth + 22
                    radius: height / 2
                    color: Theme.colors.surface
                    Row {
                        id: extras
                        anchors.centerIn: parent
                        spacing: 29
                    }
                }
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
