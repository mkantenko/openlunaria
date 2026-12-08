import QtQuick
import QtQuick.Controls.Basic
import Lunaria.Ui

ApplicationWindow {
    id: win
    width: 640
    height: 380
    visible: true
    title: "Console"
    flags: Qt.Window | Qt.FramelessWindowHint
    color: "transparent"

    AppWindowFrame {
        anchors.fill: parent
        title: win.title
        sidebar: null
        bodyColor: "#D9F5F8FB"
        content: Component { Content {} }
    }
}
