import QtQuick
import QtQuick.Controls.Basic
import Lunaria.Ui

ApplicationWindow {
    id: win
    width: 791
    height: 477
    visible: true
    title: "Console"
    flags: Qt.Window | Qt.FramelessWindowHint
    color: "transparent"

    AppWindowFrame {
        anchors.fill: parent
        title: win.title
        sidebar: null
        content: Component { Content {} }
    }
}
