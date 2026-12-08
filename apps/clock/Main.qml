pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls.Basic
import Lunaria.Ui

ApplicationWindow {
    id: win
    visible: true
    width: 720
    height: 460
    minimumWidth: 520
    minimumHeight: 360
    title: "Clock"
    flags: Qt.Window | Qt.FramelessWindowHint
    color: "transparent"

    property int page: 0

    AppWindowFrame {
        anchors.fill: parent
        title: "Clock"
        sidebarWidth: 190
        bodyColor: Theme.colors.windowBg
        sidebar: Component {
            Column {
                spacing: 2
                x: Theme.space.s
                width: parent.width - 2 * Theme.space.s
                Repeater {
                    model: ["World Clock", "Alarms", "Stopwatch", "Timers"]
                    LSidebarItem {
                        required property int index
                        required property string modelData
                        text: modelData
                        selected: win.page === index
                        onClicked: win.page = index
                    }
                }
            }
        }
        content: Component { Content { page: win.page } }
    }
}
