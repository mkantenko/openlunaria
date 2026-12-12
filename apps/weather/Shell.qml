pragma ComponentBehavior: Bound
import QtQuick
import Lunaria.Ui

// Weather window chrome: city list sidebar, forecast panel.
Item {
    id: root
    property string city: "Warsaw"

    // The city name is drawn white over the sky by Content, so the frame title stays empty.
    AppWindowFrame {
        anchors.fill: parent
        title: ""
        sidebarWidth: 217
        sidebar: Component {
            Sidebar {
                selected: root.city
                onPicked: name => root.city = name
            }
        }
        content: Component { Content { city: root.city } }
    }
}
