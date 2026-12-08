pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Lunaria.Ui

// Notification centre panel (Figma 270:737 with items, 1170:2193 empty):
// 511x542, black@0.70, radius 32, white@0.30 stroke, 16/14 padding, 13 gap.
Rectangle {
    id: root
    property var model: []
    property int count: 0
    signal dismissRequested(var n)
    signal clearAll()
    signal openSettings()

    implicitWidth: 511
    implicitHeight: 542
    radius: 32
    color: Theme.colors.glassDark
    border.width: 1
    border.color: Theme.colors.glassTile

    component FooterButton: Rectangle {
        id: fb
        property string label
        property url iconSource
        signal clicked()
        implicitWidth: row.implicitWidth + 26
        implicitHeight: 40
        radius: 23
        color: "#8F000000"
        border.width: 1
        border.color: Theme.colors.glassTileStroke
        opacity: ma.containsMouse ? 0.85 : 1
        Row {
            id: row
            anchors.centerIn: parent
            spacing: 6
            LIcon {
                anchors.verticalCenter: parent.verticalCenter
                source: fb.iconSource
                size: 20
                color: Theme.colors.onDark
            }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: fb.label
                color: Theme.colors.onDark
                font.family: Theme.font.family
                font.pixelSize: 18
                font.weight: Theme.font.weightMedium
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

    ListView {
        id: list
        anchors {
            left: parent.left; right: parent.right; top: parent.top; bottom: footer.top
            leftMargin: 16; rightMargin: 16; topMargin: 14; bottomMargin: 13
        }
        visible: root.count > 0
        clip: true
        spacing: 13
        model: root.model
        boundsBehavior: Flickable.StopAtBounds
        delegate: NotificationCard {
            required property var modelData
            width: list.width
            n: modelData
            onDismissed: root.dismissRequested(modelData)
        }
    }

    ColumnLayout {
        anchors.centerIn: parent
        visible: root.count === 0
        spacing: 10
        LIcon {
            Layout.alignment: Qt.AlignHCenter
            Layout.preferredWidth: 45
            Layout.preferredHeight: 47
            source: Qt.resolvedUrl("sparkle.svg")
            size: 47
            color: Theme.colors.onDark
        }
        Text {
            Layout.alignment: Qt.AlignHCenter
            text: "No new notifications"
            color: Theme.colors.onDark
            font.family: Theme.font.family
            font.pixelSize: 18
            font.weight: Theme.font.weightMedium
        }
        Text {
            Layout.alignment: Qt.AlignHCenter
            Layout.preferredWidth: 324
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.Wrap
            text: "You have not received any new notifications."
            color: "#B3FFFFFF"
            font.family: Theme.font.family
            font.pixelSize: 18
            font.weight: Theme.font.weightMedium
        }
    }

    RowLayout {
        id: footer
        anchors {
            left: parent.left; right: parent.right; bottom: parent.bottom
            leftMargin: 16; rightMargin: 16; bottomMargin: 13
        }
        height: 40
        FooterButton {
            iconSource: Theme.icon("lsicon-setting-filled")
            label: "Notification Settings"
            onClicked: root.openSettings()
        }
        Item { Layout.fillWidth: true }
        FooterButton {
            iconSource: Qt.resolvedUrl("clear-all.svg")
            label: "Clear all"
            onClicked: root.clearAll()
        }
    }
}
