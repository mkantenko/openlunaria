pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Effects
import Lunaria.Ui

// Lock screen content (Figma "Logon" 803:9 light, 697:720 photo, 1328:71 dark,
// 804:56 user list, 1173:3640 single user). Plain Item so it can be previewed
// offscreen; Lock.qml wraps it in WlSessionLockSurface.
// Figma positions are edge-anchored (design canvas 1830x1120), so margins are
// taken from the design and the layout holds on any screen size.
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
    // Other accounts, [{name, avatar}]. The switcher button only shows with 2+ entries.
    property var users: [{ "name": userName, "avatar": avatarSource }]
    // dark: dimmed wallpaper, muted white texts inset from the edges (1328:71).
    property bool dark: false
    // Light ink for texts on dark photos (697:720); default is the navy ink of 803:9.
    property bool lightText: false

    readonly property color ink: (dark || lightText) ? "#FFFFFF" : "#0C243B"
    readonly property bool multiUser: users.length > 1
    readonly property int inset: dark ? 91 : 0
    property bool listOpen: false

    signal submit(string password)
    signal powerClicked()
    signal settingsClicked()
    signal userSelected(string name)
    signal edited()

    function shake() { shakeAnim.restart(); }
    function clear() { field.text = ""; }
    function focusField() { if (!listOpen) field.forceActiveFocus(); }

    implicitWidth: 1830
    implicitHeight: 1120
    clip: true

    Rectangle { anchors.fill: parent; color: "#9CC7F2" }
    Image {
        anchors.fill: parent
        source: root.wallpaper
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
    }
    Rectangle { anchors.fill: parent; color: "#000000"; opacity: 0.35; visible: root.dark }

    // Bottom scrim (Rectangle 401904617): black gradient, 0 at 5% to 1, opacity .76.
    Rectangle {
        anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
        height: 208
        opacity: 0.76
        visible: !root.dark
        gradient: Gradient {
            GradientStop { position: 0.05; color: "#00000000" }
            GradientStop { position: 1.0; color: "#26000000" }
        }
    }

    // Date + big clock, top left.
    Column {
        x: root.dark ? root.inset : 56
        y: root.dark ? root.inset : 53
        spacing: 4
        Text {
            height: 37
            text: Qt.formatDateTime(root.now, "dddd, MMMM d")
            font.family: Theme.font.family; font.pixelSize: 33; font.weight: Font.DemiBold
            verticalAlignment: Text.AlignVCenter
            color: Qt.alpha(root.ink, 0.4)
        }
        Text {
            height: 135
            text: Qt.formatDateTime(root.now, "HH:mm")
            font.family: Theme.font.family; font.pixelSize: Theme.font.sizeClock; font.weight: Font.DemiBold
            font.letterSpacing: -2.6
            verticalAlignment: Text.AlignVCenter
            color: Qt.alpha(root.ink, root.dark ? 0.4 : 0.8)
        }
    }

    // Status, top right (wifi, battery, percentage).
    Row {
        visible: root.batteryText !== ""
        anchors {
            top: parent.top; right: parent.right
            topMargin: root.dark ? root.inset : 26
            rightMargin: root.dark ? root.inset : 30
        }
        spacing: 13
        opacity: root.dark ? 0.4 : 1
        LIcon { y: 2; name: "material-symbols-wifi-rounded"; size: 25; color: root.ink }
        Row {
            spacing: 4
            LIcon { y: 2; name: "majesticons-battery"; size: 25; color: root.ink; rotation: -90 }
            Text {
                text: root.batteryText
                font.family: Theme.font.family; font.pixelSize: 23; font.weight: Font.Medium
                color: root.ink
            }
        }
    }

    // Glass circle button used for settings and power.
    component GlassButton: Rectangle {
        id: btn
        property alias icon: ic.name
        property int iconSize: 25
        signal clicked()
        width: 58; height: 58; radius: 40
        color: Qt.alpha("#0C243B", area.pressed ? 0.30 : area.containsMouse ? 0.25 : 0.19)
        border.width: 1.3
        border.color: Qt.alpha("#FFFFFF", 0.58)
        LIcon { id: ic; anchors.centerIn: parent; size: btn.iconSize; color: "#FFFFFF" }
        MouseArea {
            id: area
            anchors.fill: parent; hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: btn.clicked()
        }
    }

    GlassButton {
        visible: !root.dark
        anchors { left: parent.left; bottom: parent.bottom; leftMargin: 25; bottomMargin: 20 }
        icon: "lsicon-setting-filled"; iconSize: 27
        onClicked: root.settingsClicked()
    }
    GlassButton {
        visible: !root.dark
        anchors { right: parent.right; bottom: parent.bottom; rightMargin: 24; bottomMargin: 20 }
        icon: "lucide-power"
        onClicked: root.powerClicked()
    }

    // Round avatar with initial fallback.
    component Avatar: Item {
        id: av
        property string source
        property string name
        property int d: 39
        width: d; height: d
        Rectangle {
            anchors.fill: parent; radius: width / 2
            visible: img.status !== Image.Ready
            gradient: Gradient {
                GradientStop { position: 0; color: Theme.colors.accentSysTop }
                GradientStop { position: 1; color: Theme.colors.accentSysBottom }
            }
            Text {
                anchors.centerIn: parent
                text: av.name.length ? av.name[0].toUpperCase() : "?"
                color: "#FFFFFF"
                font.family: Theme.font.family; font.pixelSize: av.d * 0.5; font.weight: Font.DemiBold
            }
        }
        Image {
            id: img
            anchors.fill: parent
            source: av.source
            fillMode: Image.PreserveAspectCrop
            sourceSize: Qt.size(av.d * 2, av.d * 2)
            visible: false
            layer.enabled: true
        }
        Rectangle { id: mask; anchors.fill: parent; radius: width / 2; visible: false; layer.enabled: true }
        MultiEffect {
            anchors.fill: parent
            source: img
            visible: img.status === Image.Ready
            maskEnabled: true
            maskSource: mask
        }
    }

    // Avatar + name chip above the field, then the password row (bottom centre).
    Column {
        id: login
        visible: !root.listOpen
        anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 20 }
        spacing: 14

        Rectangle {
            anchors.horizontalCenter: parent.horizontalCenter
            width: chipRow.width + 6; height: 53; radius: 26
            color: Qt.alpha("#FFFFFF", 0.07)
            Row {
                id: chipRow
                x: 3; anchors.verticalCenter: parent.verticalCenter
                spacing: 8
                Avatar { source: root.avatarSource; name: root.userName }
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: root.userName
                    font.family: Theme.font.family; font.pixelSize: 27; font.weight: Font.DemiBold
                    color: "#FFFFFF"
                    layer.enabled: true
                    layer.effect: MultiEffect {
                        shadowEnabled: true; shadowColor: "#1C000000"; shadowBlur: 0.6
                    }
                }
            }
        }

        Row {
            spacing: 3
            anchors.horizontalCenter: parent.horizontalCenter

            Rectangle {
                id: pill
                width: root.multiUser ? 360 : 416; height: 56; radius: 39
                color: root.failed ? Qt.alpha("#B3261E", 0.65) : Qt.alpha("#0C243B", 0.52)
                border.width: 1.2
                border.color: Qt.alpha("#FFFFFF", 0.36)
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
                    anchors { fill: parent; leftMargin: root.multiUser ? 19 : 24; rightMargin: 60 }
                    verticalAlignment: TextInput.AlignVCenter
                    echoMode: reveal.checked ? TextInput.Normal : TextInput.Password
                    passwordCharacter: "•"
                    enabled: !root.busy
                    color: "#FFFFFF"
                    selectionColor: Theme.colors.accent
                    font.family: Theme.font.family; font.pixelSize: 19; font.weight: Font.Normal
                    clip: true
                    focus: true
                    onAccepted: if (text.length) root.submit(text)
                    onTextEdited: root.edited()
                    Text {
                        anchors.fill: parent
                        verticalAlignment: Text.AlignVCenter
                        visible: field.text.length === 0
                        text: root.message !== "" ? root.message : qsTr("Enter password")
                        color: Qt.alpha("#FFFFFF", 0.45)
                        font: field.font
                        elide: Text.ElideRight
                    }
                }
                MouseArea {
                    id: reveal
                    property bool checked: false
                    anchors { right: parent.right; top: parent.top; bottom: parent.bottom; rightMargin: 6 }
                    width: 48
                    cursorShape: Qt.PointingHandCursor
                    onClicked: checked = !checked
                    LIcon {
                        anchors.centerIn: parent
                        name: "majesticons-eye"; size: 24
                        color: "#FFFFFF"
                        opacity: reveal.checked ? 1 : 0.9
                    }
                }
            }

            Rectangle {
                visible: root.multiUser
                width: 56; height: 56; radius: 39
                color: Qt.alpha("#0C243B", usersArea.pressed ? 0.62 : 0.52)
                border.width: 1.2
                border.color: Qt.alpha("#FFFFFF", 0.36)
                LIcon { anchors.centerIn: parent; name: "flowbite-users-solid"; size: 25; color: "#FFFFFF" }
                MouseArea {
                    id: usersArea
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.listOpen = true
                }
            }
        }
    }

    // User list (804:56): replaces the login stack, 356x189, bottom aligned.
    Rectangle {
        id: userList
        visible: root.listOpen
        anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 20 }
        width: 356; height: 189; radius: 26
        color: Qt.alpha("#0C243B", 0.52)
        border.width: 1.2
        border.color: Qt.alpha("#FFFFFF", 0.36)

        ListView {
            id: list
            anchors { fill: parent; topMargin: 18; bottomMargin: 18; leftMargin: 19; rightMargin: 49 }
            clip: true
            spacing: 10
            model: root.users
            delegate: Rectangle {
                id: row
                required property var modelData
                height: 39; radius: 26
                width: Math.min(list.width, rowContent.width + 5)
                color: rowArea.containsMouse ? Qt.alpha("#0C243B", 0.75) : Qt.alpha("#0C243B", 0.55)
                Row {
                    id: rowContent
                    spacing: 8
                    Avatar { source: row.modelData.avatar ?? ""; name: row.modelData.name }
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: row.modelData.name
                        font.family: Theme.font.family; font.pixelSize: 22; font.weight: Font.DemiBold
                        color: "#FFFFFF"
                    }
                }
                MouseArea {
                    id: rowArea
                    anchors.fill: parent; hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: { root.listOpen = false; root.userSelected(row.modelData.name); root.focusField(); }
                }
            }
        }
        // Scroll track + thumb (2106667249), only when the list overflows.
        Rectangle {
            visible: list.contentHeight > list.height
            x: parent.width - 18 - 4; y: 18; width: 4; height: parent.height - 36; radius: 18
            color: Qt.alpha("#FFFFFF", 0.30)
            Rectangle {
                x: -2; width: 8; radius: 18; color: "#FFFFFF"
                height: Math.max(24, parent.height * list.height / Math.max(1, list.contentHeight))
                y: list.contentHeight > list.height
                    ? (parent.height - height) * list.contentY / (list.contentHeight - list.height) : 0
            }
        }
    }

    // Keep typing going to the field wherever focus drifts; clicking away closes the list.
    MouseArea {
        anchors.fill: parent; z: -1
        onClicked: { root.listOpen = false; root.focusField(); }
    }
    Keys.onEscapePressed: { root.listOpen = false; root.focusField(); }
    Component.onCompleted: focusField()
}
