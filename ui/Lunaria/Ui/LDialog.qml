import QtQuick

// Content-only dialog card (title, message, body, buttons). Host it in a window, layer
// surface or overlay; it does not manage its own visibility.
//   light (default): New Tag dialog 233:116 - #F5F8FB card, left title, right-aligned buttons.
//   dark: system dialog 356:9 - black@0.70 glass card, centred text, full-width stacked
//         buttons (use LButton { dark: true; sys: true; kind: "outline" / "primary" }).
Rectangle {
    id: root
    property string title
    property string message
    property bool dark: false
    default property alias body: bodyCol.data
    property alias buttons: btnRow.data

    implicitWidth: dark ? 550 : 600
    implicitHeight: col.implicitHeight + 2 * pad
    readonly property int pad: dark ? 24 : 19
    radius: dark ? Theme.radius.dialog : 23
    color: dark ? Theme.colors.glassDark : Theme.colors.dialogBg
    border.width: dark ? 1 : 0
    border.color: Theme.colors.glassStroke

    Column {
        id: col
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.margins: root.pad
        spacing: root.dark ? 18 : 14

        Text {
            width: parent.width
            leftPadding: root.dark ? 0 : 8
            text: root.title
            visible: text !== ""
            horizontalAlignment: root.dark ? Text.AlignHCenter : Text.AlignLeft
            font.family: Theme.font.family
            font.pixelSize: root.dark ? 27 : 35
            font.weight: root.dark ? Theme.font.weightBold : Theme.font.weightStrong
            color: root.dark ? Theme.colors.onDark : Theme.colors.text
            wrapMode: Text.Wrap
        }
        Text {
            width: parent.width
            text: root.message
            visible: text !== ""
            horizontalAlignment: root.dark ? Text.AlignHCenter : Text.AlignLeft
            font.family: Theme.font.family
            font.pixelSize: root.dark ? Theme.font.sizeS : Theme.font.sizeM
            font.weight: Theme.font.weight
            color: root.dark ? Theme.colors.onDarkMuted : Theme.colors.textMuted
            wrapMode: Text.Wrap
        }
        Column { id: bodyCol; width: parent.width; spacing: Theme.space.m }
        Flow {
            id: btnRow
            width: parent.width
            spacing: root.dark ? 14 : 8
            flow: root.dark ? Flow.TopToBottom : Flow.LeftToRight
            layoutDirection: root.dark ? Qt.LeftToRight : Qt.RightToLeft
            onChildrenChanged: if (root.dark) for (let i = 0; i < children.length; ++i) children[i].width = Qt.binding(() => btnRow.width)
        }
    }
}
