pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Lunaria.Ui

// One notification card (Figma 270:737 "Frame 2106667232": 479 wide, radius 22,
// black@0.70 with a white@0.30 stroke, 16px padding, 39px icon, 19px gap).
// `n` is a Quickshell Notification (or any object with appName, appIcon, image,
// summary, body, actions[{text, invoke()}], and optionally `time`).
Rectangle {
    id: root
    property var n
    // kept for callers; popup and centre cards share the same look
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
    readonly property url fallbackIcon: Qt.resolvedUrl("app-icon-default.png")

    implicitWidth: 479
    implicitHeight: col.implicitHeight + 32
    radius: 22
    color: "#B3000000"
    border.width: 1
    border.color: Theme.colors.glassTile

    ColumnLayout {
        id: col
        anchors { left: parent.left; right: parent.right; top: parent.top; margins: 16 }
        spacing: 8

        RowLayout {
            Layout.fillWidth: true
            spacing: 19

            Image {
                id: img
                Layout.alignment: Qt.AlignTop
                Layout.preferredWidth: 39
                Layout.preferredHeight: 39
                source: root.shownImage !== "" ? root.shownImage : root.fallbackIcon
                sourceSize: Qt.size(78, 78)
                fillMode: Image.PreserveAspectFit
                smooth: true
                mipmap: true
                onStatusChanged: if (status === Image.Error && source !== root.fallbackIcon) source = root.fallbackIcon
            }

            ColumnLayout {
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignTop
                spacing: 6

                RowLayout {
                    Layout.fillWidth: true
                    Layout.topMargin: 2
                    Layout.preferredHeight: 24
                    spacing: 0
                    Text {
                        Layout.fillWidth: true
                        text: root.n ? root.n.summary : ""
                        elide: Text.ElideRight
                        color: Theme.colors.onDark
                        font.family: Theme.font.family
                        font.pixelSize: 18
                        font.weight: Theme.font.weightMedium
                    }
                    Text {
                        Layout.rightMargin: root.floating ? 0 : 16
                        text: Qt.formatTime(root.stamp, "hh:mm")
                        color: "#8CD3E3F2"
                        font.family: Theme.font.family
                        font.pixelSize: 18
                        font.weight: Theme.font.weightMedium
                    }
                    Item {
                        visible: !root.floating
                        Layout.preferredWidth: 23
                        Layout.preferredHeight: 24
                        LIcon {
                            anchors.centerIn: parent
                            name: "lucide-x"
                            size: 23
                            color: Theme.colors.onDark
                            opacity: closeArea.containsMouse ? 1 : 0.72
                        }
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
                    color: Theme.colors.onDark
                    font.family: Theme.font.family
                    font.pixelSize: 18
                    font.weight: Theme.font.weightRegular
                }
            }
        }

        RowLayout {
            Layout.fillWidth: true
            Layout.leftMargin: 39 + 19
            visible: actionRep.count > 0
            spacing: 8
            Repeater {
                id: actionRep
                model: root.n && root.n.actions ? root.n.actions : []
                delegate: Rectangle {
                    required property var modelData
                    implicitWidth: lbl.implicitWidth + 26
                    implicitHeight: 32
                    radius: 23
                    color: ma.containsMouse ? "#8F000000" : "#8F000000"
                    border.width: 1
                    border.color: Theme.colors.glassTileStroke
                    opacity: ma.containsMouse ? 0.85 : 1
                    Text {
                        id: lbl
                        anchors.centerIn: parent
                        text: parent.modelData.text
                        color: Theme.colors.onDark
                        font.family: Theme.font.family
                        font.pixelSize: 18
                        font.weight: Theme.font.weightMedium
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
