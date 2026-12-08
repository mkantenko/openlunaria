import QtQuick
import Lunaria.Ui

// Lock screen content (Figma "Logon", node 136:205). Plain Item so it can be
// previewed offscreen; Lock.qml wraps it in WlSessionLockSurface.
Item {
    id: root

    property string wallpaper: ""
    property date now: new Date()
    property string userName: "user"
    property string avatarSource: ""     // empty or unloadable -> initial letter
    property string batteryText: ""      // e.g. "100%"; empty hides the indicator
    property string message: ""          // PAM prompt / error text
    property bool busy: false
    property bool failed: false

    signal submit(string password)
    signal powerClicked()
    signal edited()

    function shake() { shakeAnim.restart(); }
    function clear() { field.text = ""; }
    function focusField() { field.forceActiveFocus(); }

    implicitWidth: 1280
    implicitHeight: 800
    clip: true

    Rectangle { anchors.fill: parent; color: "#9CC7F2" }
    Image {
        anchors.fill: parent
        source: root.wallpaper
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
    }

    // Date + big clock, top left.
    Column {
        x: 32; y: 28
        spacing: 0
        Text {
            text: Qt.formatDateTime(root.now, "dddd, MMMM d")
            font.family: Theme.font.family; font.pixelSize: Theme.font.sizeM; font.weight: Font.DemiBold
            color: "#0B1620"
        }
        Text {
            text: Qt.formatDateTime(root.now, "HH:mm")
            font.family: Theme.font.family; font.pixelSize: Theme.font.sizeClock; font.weight: Font.Bold
            color: "#0B1620"
        }
    }

    // Status, top right.
    Text {
        visible: root.batteryText !== ""
        anchors { top: parent.top; right: parent.right; topMargin: 24; rightMargin: 28 }
        text: root.batteryText
        font.family: Theme.font.family; font.pixelSize: Theme.font.sizeS; font.weight: Font.Medium
        color: "#0B1620"
    }

    // Avatar + name + password pill, bottom centre.
    Column {
        id: login
        anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 28 }
        spacing: 10

        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: 8
            Rectangle {
                width: 28; height: 28; radius: 14
                color: Theme.colors.accent
                clip: true
                Text {
                    anchors.centerIn: parent
                    visible: avatar.status !== Image.Ready
                    text: root.userName.length ? root.userName[0].toUpperCase() : "?"
                    color: Theme.colors.accentText
                    font.family: Theme.font.family; font.pixelSize: Theme.font.sizeM; font.weight: Font.DemiBold
                }
                Image {
                    id: avatar
                    anchors.fill: parent
                    source: root.avatarSource
                    fillMode: Image.PreserveAspectCrop
                    sourceSize: Qt.size(56, 56)
                }
            }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: root.userName
                font.family: Theme.font.family; font.pixelSize: Theme.font.sizeM; font.weight: Font.DemiBold
                color: "#FFFFFF"
                style: Text.Outline; styleColor: "#40000000"
            }
        }

        Rectangle {
            id: pill
            width: 300; height: 40
            radius: height / 2
            color: root.failed ? "#CCB3261E" : "#B32D4A66"
            border.width: 1
            border.color: Qt.rgba(1, 1, 1, 0.18)
            Behavior on color { ColorAnimation { duration: Theme.motion.fast } }

            transform: Translate { id: shakeOffset }
            SequentialAnimation {
                id: shakeAnim
                NumberAnimation { target: shakeOffset; property: "x"; to: -14; duration: 50 }
                NumberAnimation { target: shakeOffset; property: "x"; to: 14; duration: 90 }
                NumberAnimation { target: shakeOffset; property: "x"; to: -9; duration: 80 }
                NumberAnimation { target: shakeOffset; property: "x"; to: 9; duration: 70 }
                NumberAnimation { target: shakeOffset; property: "x"; to: 0; duration: 50 }
            }

            TextInput {
                id: field
                anchors { fill: parent; leftMargin: 18; rightMargin: 44 }
                verticalAlignment: TextInput.AlignVCenter
                echoMode: reveal.checked ? TextInput.Normal : TextInput.Password
                passwordCharacter: "•"
                enabled: !root.busy
                color: "#FFFFFF"
                selectionColor: Theme.colors.accent
                font.family: Theme.font.family; font.pixelSize: Theme.font.sizeS
                clip: true
                focus: true
                onAccepted: if (text.length) root.submit(text)
                onTextEdited: root.edited()
                Text {
                    anchors.fill: parent
                    verticalAlignment: Text.AlignVCenter
                    visible: field.text.length === 0
                    text: root.message !== "" ? root.message : qsTr("Enter password")
                    color: "#B3FFFFFF"
                    font: field.font
                    elide: Text.ElideRight
                }
            }
            MouseArea {
                id: reveal
                property bool checked: false
                anchors { right: parent.right; top: parent.top; bottom: parent.bottom }
                width: 40
                cursorShape: Qt.PointingHandCursor
                onClicked: checked = !checked
                Text {
                    anchors.centerIn: parent
                    text: reveal.checked ? "◎" : "◉"
                    color: "#E6FFFFFF"; font.pixelSize: Theme.font.sizeM
                }
            }
        }
    }

    // Power, bottom right.
    Rectangle {
        anchors { right: parent.right; bottom: parent.bottom; rightMargin: 20; bottomMargin: 20 }
        width: 32; height: 32; radius: 16
        color: powerArea.containsMouse ? "#66FFFFFF" : "#40FFFFFF"
        Text { anchors.centerIn: parent; text: "⏻"; color: "#FFFFFF"; font.pixelSize: Theme.font.sizeM }
        MouseArea {
            id: powerArea
            anchors.fill: parent; hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: root.powerClicked()
        }
    }

    // Keep typing going to the field wherever focus drifts.
    MouseArea { anchors.fill: parent; z: -1; onClicked: root.focusField() }
    Component.onCompleted: focusField()
}
