pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Lunaria.Ui

// One notification row/card. `n` is a Quickshell Notification (or any object
// with appName, appIcon, image, summary, body, actions[{text, invoke()}], and
// optionally `time`).
Rectangle {
    id: root
    property var n
    // popup cards use a stronger fill because they float over the wallpaper
    property bool floating: false
    property date stamp: (n && n.time) ? n.time : new Date()
    signal dismissed()

    function iconSource(name: string): string {
        if (!name)
            return "";
        if (name.startsWith("/") || name.startsWith("file:") || name.startsWith("image:") || name.startsWith("qrc:"))
            return name;
        return "image://icon/" + name;
    }
    readonly property string shownImage: n ? iconSource(n.image || n.appIcon) : ""

    implicitHeight: col.implicitHeight + Theme.space.m * 2
    radius: Theme.radius.card
    color: floating ? "#E02D3E4D" : "#26FFFFFF"

    ColumnLayout {
        id: col
        anchors.fill: parent
        anchors.margins: Theme.space.m
        spacing: Theme.space.s

        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.space.m

            Item {
                Layout.alignment: Qt.AlignTop
                Layout.preferredWidth: 28
                Layout.preferredHeight: 28
                Rectangle {
                    anchors.fill: parent
                    radius: width / 2
                    color: "#33FFFFFF"
                    visible: img.status !== Image.Ready
                    Text {
                        anchors.centerIn: parent
                        text: root.n && root.n.appName ? root.n.appName.charAt(0).toUpperCase() : ""
                        color: Theme.colors.taskbarText
                        font.family: Theme.font.family
                        font.pixelSize: Theme.font.sizeS
                        font.bold: true
                    }
                }
                Image {
                    id: img
                    anchors.fill: parent
                    source: root.shownImage
                    sourceSize: Qt.size(56, 56)
                    fillMode: Image.PreserveAspectCrop
                    smooth: true
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 2
                RowLayout {
                    Layout.fillWidth: true
                    Text {
                        Layout.fillWidth: true
                        text: root.n ? root.n.summary : ""
                        elide: Text.ElideRight
                        color: Theme.colors.taskbarText
                        font.family: Theme.font.family
                        font.pixelSize: Theme.font.sizeM
                        font.weight: Font.Medium
                    }
                    Text {
                        text: Qt.formatTime(root.stamp, "hh:mm")
                        color: "#99FFFFFF"
                        font.family: Theme.font.family
                        font.pixelSize: Theme.font.sizeS
                    }
                    Text {
                        id: closeX
                        text: "×"
                        color: closeArea.containsMouse ? Theme.colors.taskbarText : "#99FFFFFF"
                        font.pixelSize: Theme.font.sizeL
                        MouseArea {
                            id: closeArea
                            anchors.fill: parent
                            anchors.margins: -4
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.dismissed()
                        }
                    }
                }
                Text {
                    Layout.fillWidth: true
                    visible: text.length > 0
                    text: root.n ? root.n.body : ""
                    textFormat: Text.StyledText
                    wrapMode: Text.Wrap
                    maximumLineCount: 4
                    elide: Text.ElideRight
                    color: "#CCFFFFFF"
                    font.family: Theme.font.family
                    font.pixelSize: Theme.font.sizeS
                }
            }
        }

        RowLayout {
            Layout.fillWidth: true
            Layout.leftMargin: 28 + Theme.space.m
            visible: actionRep.count > 0
            spacing: Theme.space.s
            Repeater {
                id: actionRep
                model: root.n && root.n.actions ? root.n.actions : []
                delegate: Rectangle {
                    required property var modelData
                    implicitWidth: lbl.implicitWidth + Theme.space.l * 2
                    implicitHeight: 26
                    radius: Theme.radius.pill
                    color: ma.containsMouse ? "#33FFFFFF" : "transparent"
                    border.width: 1
                    border.color: "#4DFFFFFF"
                    Text {
                        id: lbl
                        anchors.centerIn: parent
                        text: parent.modelData.text
                        color: Theme.colors.taskbarText
                        font.family: Theme.font.family
                        font.pixelSize: Theme.font.sizeS
                    }
                    MouseArea {
                        id: ma
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: parent.modelData.invoke()
                    }
                }
            }
        }
    }
}
