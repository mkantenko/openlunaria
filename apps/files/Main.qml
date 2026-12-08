pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls.Basic
import Lunaria.Ui

ApplicationWindow {
    id: win
    width: 1000
    height: 607
    visible: true
    title: "Files"
    flags: Qt.Window | Qt.FramelessWindowHint
    color: "transparent"

    property string place: "Documents"

    AppWindowFrame {
        anchors.fill: parent
        title: win.place
        sidebar: Component {
            Sidebar {
                selected: win.place
                onPicked: name => win.place = name
                onAddTag: tagDialog.visible = true
            }
        }
        content: Component { Content {} }
        titleBarLeading: [
            LIcon { name: "material-symbols-arrow-back-2-rounded"; size: 22; color: Theme.colors.text },
            LIcon { name: "material-symbols-arrow-back-2-rounded"; size: 22; color: Theme.colors.text; rotation: 180 }
        ]
        titleBarExtras: [
            LIcon { name: "material-symbols-cards-outline-rounded"; size: 22; color: Theme.colors.text },
            LIcon { name: "material-symbols-sell-outline"; size: 22; color: Theme.colors.text },
            LIcon { name: "material-symbols-more-horiz"; size: 22; color: Theme.colors.text }
        ]
    }

    Rectangle {
        id: tagDialog
        visible: false
        anchors.fill: parent
        radius: Theme.radius.window
        color: "#59000000"
        MouseArea { anchors.fill: parent }
        NewTagDialog {
            anchors.centerIn: parent
            width: Math.min(600, parent.width - 48)
            onCreated: tagDialog.visible = false
            onCancelled: tagDialog.visible = false
        }
    }
}
