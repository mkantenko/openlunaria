import QtQuick
import QtQuick.Controls.Basic
import Lunaria.Ui

ApplicationWindow {
    id: win
    width: 760
    height: 460
    visible: true
    title: "Weather"
    flags: Qt.Window | Qt.FramelessWindowHint
    color: "transparent"

    property string city: "Warsaw"

    AppWindowFrame {
        anchors.fill: parent
        title: win.city
        sidebarWidth: 190
        sidebar: Component {
            Sidebar {
                selected: win.city
                onPicked: name => win.city = name
            }
        }
        content: Component { Content { city: win.city } }
    }
}
