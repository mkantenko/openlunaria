import QtQuick
import QtQuick.Controls.Basic
import Lunaria.Ui

ApplicationWindow {
    id: win
    visible: true
    width: 312
    height: 480
    minimumWidth: 280
    minimumHeight: 440
    title: "Calculator"
    flags: Qt.Window | Qt.FramelessWindowHint
    color: "transparent"

    AppWindowFrame {
        anchors.fill: parent
        title: "Calculator"
        content: Component { Content { } }
    }
}
