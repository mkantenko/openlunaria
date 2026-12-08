pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls.Basic
import Lunaria.Ui

ApplicationWindow {
    id: win
    width: 573
    height: 366
    visible: true
    title: "Music"
    flags: Qt.Window | Qt.FramelessWindowHint
    color: "transparent"

    AppWindowFrame {
        anchors.fill: parent
        title: ""   // the Figma title sits between the pills, drawn by Content
        sidebar: null
        titleBarLeading: [
            LIcon { name: "fa7-solid-file-import"; size: Theme.size.iconSm; color: Theme.colors.text },
            LIcon { name: "carbon-shrink-screen-filled"; size: Theme.size.iconSm; color: Theme.colors.text }
        ]
        content: Component { Content { title: win.title } }
    }
}
