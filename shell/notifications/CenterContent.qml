pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Lunaria.Ui

// Notification centre panel (Figma "Notification": list with footer, empty state).
Rectangle {
    id: root
    property var model: []
    property int count: 0
    signal dismissRequested(var n)
    signal clearAll()
    signal openSettings()

    implicitWidth: 400
    implicitHeight: count === 0 ? 300 : Math.max(200, Math.min(560, list.contentHeight + footer.height + Theme.space.m * 3 + Theme.space.s))
    radius: Theme.radius.window
    color: "#EB2D3E4D"

    component FooterButton: Rectangle {
        id: fb
        property string label
        property string glyph
        signal clicked()
        implicitWidth: row.implicitWidth + Theme.space.l * 2
        implicitHeight: 30
        radius: Theme.radius.pill
        color: ma.containsMouse ? "#33FFFFFF" : "transparent"
        border.width: 1
        border.color: "#4DFFFFFF"
        Row {
            id: row
            anchors.centerIn: parent
            spacing: 6
            Text {
                text: fb.glyph
                color: Theme.colors.taskbarText
                font.pixelSize: Theme.font.sizeS
                anchors.verticalCenter: parent.verticalCenter
            }
            Text {
                text: fb.label
                color: Theme.colors.taskbarText
                font.family: Theme.font.family
                font.pixelSize: Theme.font.sizeS
                anchors.verticalCenter: parent.verticalCenter
            }
        }
        MouseArea {
            id: ma
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: fb.clicked()
        }
    }

    // list
    ListView {
        id: list
        anchors {
            left: parent.left; right: parent.right; top: parent.top; bottom: footer.top
            margins: Theme.space.m
        }
        visible: root.count > 0
        clip: true
        spacing: Theme.space.s
        model: root.model
        boundsBehavior: Flickable.StopAtBounds
        delegate: NotificationCard {
            required property var modelData
            width: list.width
            n: modelData
            onDismissed: root.dismissRequested(modelData)
        }
    }

    // empty state
    ColumnLayout {
        anchors.centerIn: parent
        visible: root.count === 0
        spacing: Theme.space.xs
        Text {
            Layout.alignment: Qt.AlignHCenter
            text: "✦"
            color: Theme.colors.taskbarText
            font.pixelSize: 32
        }
        Text {
            Layout.alignment: Qt.AlignHCenter
            text: "No new notifications"
            color: Theme.colors.taskbarText
            font.family: Theme.font.family
            font.pixelSize: Theme.font.sizeM
            font.weight: Font.Medium
        }
        Text {
            Layout.alignment: Qt.AlignHCenter
            Layout.preferredWidth: 240
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.Wrap
            text: "You have not received any new notifications."
            color: "#99FFFFFF"
            font.family: Theme.font.family
            font.pixelSize: Theme.font.sizeS
        }
    }

    RowLayout {
        id: footer
        anchors {
            left: parent.left; right: parent.right; bottom: parent.bottom
            margins: Theme.space.m
        }
        height: 30
        FooterButton {
            glyph: "⚙"
            label: "Notification Settings"
            onClicked: root.openSettings()
        }
        Item { Layout.fillWidth: true }
        FooterButton {
            glyph: "✕"
            label: "Clear all"
            onClicked: root.clearAll()
        }
    }
}
