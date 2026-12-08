import QtQuick

// Content-only dialog card (title, message, buttons row). Host it in a window,
// layer surface or overlay; it does not manage its own visibility.
Rectangle {
    id: root
    property string title
    property string message
    default property alias body: bodyCol.data
    property alias buttons: btnRow.data

    implicitWidth: 360
    implicitHeight: col.implicitHeight + 2 * Theme.space.xl
    radius: Theme.radius.card
    color: Theme.colors.surface
    border.width: 1
    border.color: Theme.colors.divider

    Column {
        id: col
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.margins: Theme.space.xl
        spacing: Theme.space.m

        Text {
            width: parent.width
            text: root.title
            visible: text !== ""
            font.family: Theme.font.family
            font.pixelSize: Theme.font.sizeL
            font.weight: Font.DemiBold
            color: Theme.colors.text
            wrapMode: Text.Wrap
        }
        Text {
            width: parent.width
            text: root.message
            visible: text !== ""
            font.family: Theme.font.family
            font.pixelSize: Theme.font.sizeM
            color: Theme.colors.textMuted
            wrapMode: Text.Wrap
        }
        Column { id: bodyCol; width: parent.width; spacing: Theme.space.s }
        Row {
            id: btnRow
            anchors.right: parent.right
            spacing: Theme.space.s
            layoutDirection: Qt.LeftToRight
        }
    }
}
