pragma ComponentBehavior: Bound
import QtQuick
import Lunaria.Ui

// Settings window chrome: sidebar with the page list, content panel with the active page.
Item {
    id: root
    property string page: "Appearance"
    property string sub: ""     // sub page opened from the current page ("" = the page itself)

    AppWindowFrame {
        anchors.fill: parent
        title: root.sub !== "" ? root.sub : root.page
        sidebarWidth: 236
        sidebar: Component {
            Sidebar {
                selected: root.page
                onPicked: name => { root.sub = ""; root.page = name }
            }
        }
        content: Component {
            Content {
                page: root.page
                sub: root.sub
                onOpen: name => root.sub = name
                onBack: root.sub = ""
            }
        }
    }
}
