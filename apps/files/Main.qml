pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls.Basic
import Lunaria.Ui

ApplicationWindow {
    id: win
    width: 760
    height: 500
    visible: true
    title: "Files"
    flags: Qt.Window | Qt.FramelessWindowHint
    color: "transparent"

    property string place: "Documents"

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
        titleBarExtras: [
            Text { text: "‹  ›"; color: Theme.colors.textMuted; font.pixelSize: Theme.font.sizeL },
            Text { text: "⋯"; color: Theme.colors.textMuted; font.pixelSize: Theme.font.sizeL }
        ]
    }
}
