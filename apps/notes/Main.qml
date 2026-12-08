pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls.Basic
import Lunaria.Ui

ApplicationWindow {
    id: win
    width: 898
    height: 581
    visible: true
    title: "Notes"
    flags: Qt.Window | Qt.FramelessWindowHint
    color: "transparent"

    property int current: -1

    AppWindowFrame {
        anchors.fill: parent
        sidebarWidth: 304
        sidebar: Component {
            Sidebar {
                current: win.current
                onPicked: i => win.current = i
            }
        }
        content: Component { Content { noteIndex: win.current } }
        titleBarLeading: [
            LIcon { name: "pajamas-preferences"; size: 22; color: Theme.colors.text }
        ]
    }
}
