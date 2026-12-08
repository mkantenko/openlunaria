import QtQuick
import QtQuick.Controls.Basic
import Lunaria.Ui

ApplicationWindow {
    id: win
    width: 720
    height: 640
    visible: true
    title: "Settings"
    flags: Qt.Window | Qt.FramelessWindowHint
    color: "transparent"

    property string page: "Appearance"

    AppWindowFrame {
        anchors.fill: parent
        title: win.page
        sidebarWidth: 190
        sidebar: Component {
            Sidebar {
                selected: win.page
                onPicked: name => win.page = name
            }
        }
        content: Component { Content { page: win.page } }
    }
}
