pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls.Basic
import Lunaria.Ui

ApplicationWindow {
    id: win
    width: 820
    height: 540
    visible: true
    title: "Music"
    flags: Qt.Window | Qt.FramelessWindowHint
    color: "transparent"

    property string place: "Albums"

    AppWindowFrame {
        anchors.fill: parent
        title: win.place
        sidebarWidth: 190
        sidebar: Component {
            Sidebar {
                selected: win.place
                onPicked: name => win.place = name
            }
        }
        content: Component { Content {} }
    }
}
