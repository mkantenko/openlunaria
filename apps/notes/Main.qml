pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls.Basic
import Lunaria.Ui

ApplicationWindow {
    id: win
    width: 780
    height: 480
    visible: true
    title: "Notes"
    flags: Qt.Window | Qt.FramelessWindowHint
    color: "transparent"

    property int current: -1

    AppWindowFrame {
        anchors.fill: parent
        title: win.current < 0 ? "Notes" : "Note"
        sidebarWidth: 290
        sidebar: Component {
            Sidebar {
                current: win.current
                onPicked: i => win.current = i
            }
        }
        content: Component { Content { noteIndex: win.current } }
    }
}
