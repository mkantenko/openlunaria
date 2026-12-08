pragma ComponentBehavior: Bound
import QtQuick
import Lunaria.Ui

// "Index" launcher card (Figma 136:205). Plain Item so it can be previewed.
// `entries`: [{ name, genericName, comment, iconUrl, categories: [string], key }]
// Collapsed: search + "View all apps" row. Typing: result list. View all: category pills + grid.
Item {
    id: root

    property var entries: []
    property string query: ""
    property bool showAll: false
    property string category: ""     // "" = All, else a freedesktop main category
    property int currentIndex: 0

    signal launch(var entry)
    signal dismissed()

    readonly property int columns: 6
    readonly property int cardWidth: 560
    readonly property var categoryList: [
        { label: "All", id: "" },
        { label: "Productivity", id: "Office" },
        { label: "Internet", id: "Network" },
        { label: "Multimedia", id: "AudioVideo" },
        { label: "Games", id: "Game" },
        { label: "Utilities", id: "Utility" },
        { label: "Development", id: "Development" },
        { label: "System", id: "System" }
    ]
    readonly property bool searching: query.length > 0
    readonly property var shown: computeShown()
    readonly property int rowCount: searching ? shown.length : (showAll ? shown.length : 1)

    function computeShown() {
        const q = query.trim().toLowerCase()
        let out = []
        if (q.length > 0) {
            for (const e of entries) {
                const n = (e.name || "").toLowerCase()
                let score = -1
                if (n.startsWith(q)) score = 0
                else if (n.indexOf(" " + q) >= 0) score = 1
                else if (n.indexOf(q) >= 0) score = 2
                else if ((e.genericName || "").toLowerCase().indexOf(q) >= 0) score = 3
                else if ((e.comment || "").toLowerCase().indexOf(q) >= 0) score = 4
                if (score >= 0) out.push({ e: e, s: score })
            }
            out.sort((a, b) => a.s - b.s || a.e.name.localeCompare(b.e.name))
            return out.map(x => x.e)
        }
        out = entries.filter(e => category === "" || (e.categories || []).indexOf(category) >= 0)
        return out.slice().sort((a, b) => a.name.localeCompare(b.name))
    }

    function activate() {
        if (searching || showAll) {
            if (currentIndex >= 0 && currentIndex < shown.length) root.launch(shown[currentIndex])
        } else {
            showAll = true
            currentIndex = 0
        }
    }

    function move(dx, dy) {
        if (rowCount === 0) return
        let i = currentIndex
        if (showAll && !searching) i += dx + dy * columns
        else i += dy
        currentIndex = Math.max(0, Math.min(rowCount - 1, i))
    }

    function reset() {
        query = ""; showAll = false; category = ""; currentIndex = 0
        field.text = ""
        field.forceActiveFocus()
    }

    onQueryChanged: currentIndex = 0
    onCategoryChanged: currentIndex = 0

    readonly property int gridHeight: 4 * 92 + 8
    readonly property int bodyHeight: searching ? Math.max(1, Math.min(shown.length, 6)) * 52
                                      : showAll ? 36 + Theme.space.m + gridHeight
                                                : 52

    implicitWidth: cardWidth
    implicitHeight: 2 * Theme.space.m + 44 + Theme.space.s + bodyHeight
    Behavior on implicitHeight { NumberAnimation { duration: Theme.motion.normal; easing.type: Theme.motion.easing } }

    // Frosted dark card. The compositor blurs behind the surface.
    Rectangle {
        anchors.fill: parent
        radius: Theme.radius.window
        color: Qt.rgba(0.176, 0.243, 0.302, 0.82)
        border.width: 1
        border.color: Qt.rgba(1, 1, 1, 0.14)
        clip: true
    }

    Column {
        anchors.fill: parent
        anchors.margins: Theme.space.m
        spacing: Theme.space.s

        // Search field
        Rectangle {
            width: parent.width
            height: 44
            radius: Theme.radius.card
            color: Qt.rgba(1, 1, 1, 0.12)
            border.width: field.activeFocus ? 1 : 0
            border.color: Qt.rgba(1, 1, 1, 0.3)

            Text {
                id: glass
                x: Theme.space.m
                anchors.verticalCenter: parent.verticalCenter
                text: "⌕"
                font.pixelSize: 20
                color: Qt.rgba(1, 1, 1, 0.7)
            }
            TextInput {
                id: field
                anchors.left: glass.right
                anchors.leftMargin: Theme.space.s
                anchors.right: parent.right
                anchors.rightMargin: Theme.space.m
                anchors.verticalCenter: parent.verticalCenter
                font.family: Theme.font.family
                font.pixelSize: Theme.font.sizeL - 2
                color: "white"
                selectionColor: Theme.colors.accent
                focus: true
                clip: true
                onTextChanged: root.query = text
                Keys.onPressed: event => {
                    switch (event.key) {
                    case Qt.Key_Escape: root.dismissed(); event.accepted = true; break
                    case Qt.Key_Return:
                    case Qt.Key_Enter: root.activate(); event.accepted = true; break
                    case Qt.Key_Down: root.move(0, 1); event.accepted = true; break
                    case Qt.Key_Up: root.move(0, -1); event.accepted = true; break
                    case Qt.Key_Right: if (root.showAll && !root.searching) { root.move(1, 0); event.accepted = true } break
                    case Qt.Key_Left: if (root.showAll && !root.searching) { root.move(-1, 0); event.accepted = true } break
                    }
                }
                Text {
                    visible: field.text.length === 0
                    anchors.verticalCenter: parent.verticalCenter
                    text: "Search"
                    font: field.font
                    color: Qt.rgba(1, 1, 1, 0.55)
                }
            }
        }

        // Collapsed: "View all apps"
        Rectangle {
            visible: !root.searching && !root.showAll
            width: parent.width
            height: 52
            radius: Theme.radius.card
            color: root.currentIndex === 0 ? Qt.rgba(1, 1, 1, 0.18) : (allMouse.containsMouse ? Qt.rgba(1, 1, 1, 0.1) : "transparent")
            Row {
                anchors.verticalCenter: parent.verticalCenter
                x: Theme.space.m
                spacing: Theme.space.m
                Text { text: "▦"; font.pixelSize: 18; color: Qt.rgba(1, 1, 1, 0.8); anchors.verticalCenter: parent.verticalCenter }
                Text {
                    text: "View all apps"
                    font.family: Theme.font.family
                    font.pixelSize: Theme.font.sizeM
                    color: "white"
                    anchors.verticalCenter: parent.verticalCenter
                }
            }
            MouseArea {
                id: allMouse
                anchors.fill: parent
                hoverEnabled: true
                onClicked: { root.showAll = true; root.currentIndex = 0; field.forceActiveFocus() }
            }
        }

        // Search results
        ListView {
            id: results
            visible: root.searching
            width: parent.width
            height: root.bodyHeight
            interactive: contentHeight > height
            clip: true
            model: root.searching ? root.shown : []
            currentIndex: root.currentIndex
            highlightFollowsCurrentItem: true
            highlightMoveDuration: 0
            delegate: Rectangle {
                id: rdlg
                required property var modelData
                required property int index
                width: results.width
                height: 52
                radius: Theme.radius.card
                color: rdlg.index === root.currentIndex ? Qt.rgba(1, 1, 1, 0.18) : (rowMouse.containsMouse ? Qt.rgba(1, 1, 1, 0.1) : "transparent")
                Row {
                    anchors.verticalCenter: parent.verticalCenter
                    x: Theme.space.m
                    spacing: Theme.space.m
                    Image {
                        source: rdlg.modelData.iconUrl
                        sourceSize: Qt.size(64, 64)
                        width: 32; height: 32
                        anchors.verticalCenter: parent.verticalCenter
                    }
                    Column {
                        anchors.verticalCenter: parent.verticalCenter
                        Text {
                            text: rdlg.modelData.name
                            font.family: Theme.font.family
                            font.pixelSize: Theme.font.sizeM
                            color: "white"
                        }
                        Text {
                            visible: text.length > 0
                            text: rdlg.modelData.genericName || ""
                            font.family: Theme.font.family
                            font.pixelSize: Theme.font.sizeXs
                            color: Qt.rgba(1, 1, 1, 0.6)
                        }
                    }
                }
                MouseArea {
                    id: rowMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    onClicked: root.launch(rdlg.modelData)
                }
            }
            Text {
                visible: root.shown.length === 0
                anchors.centerIn: parent
                text: "No apps found"
                font.family: Theme.font.family
                font.pixelSize: Theme.font.sizeM
                color: Qt.rgba(1, 1, 1, 0.6)
            }
        }

        // Category pills + grid
        Column {
            visible: root.showAll && !root.searching
            width: parent.width
            spacing: Theme.space.m

            Flickable {
                width: parent.width
                height: 36
                contentWidth: pills.width
                clip: true
                interactive: contentWidth > width
                Row {
                    id: pills
                    spacing: Theme.space.s
                    Repeater {
                        model: root.categoryList
                        delegate: Rectangle {
                            id: pdlg
                required property var modelData
                            readonly property bool active: root.category === pdlg.modelData.id
                            height: 32
                            width: pillText.implicitWidth + 2 * Theme.space.m
                            radius: Theme.radius.pill
                            color: active ? "white" : Qt.rgba(1, 1, 1, 0.14)
                            Text {
                                id: pillText
                                anchors.centerIn: parent
                                text: pdlg.modelData.label
                                font.family: Theme.font.family
                                font.pixelSize: Theme.font.sizeS
                                color: parent.active ? Theme.colors.text : "white"
                            }
                            MouseArea {
                                anchors.fill: parent
                                onClicked: { root.category = pdlg.modelData.id; field.forceActiveFocus() }
                            }
                        }
                    }
                }
            }

            GridView {
                id: grid
                width: parent.width
                height: root.gridHeight
                cellWidth: width / root.columns
                cellHeight: 92
                clip: true
                model: root.showAll && !root.searching ? root.shown : []
                currentIndex: root.currentIndex
                highlightMoveDuration: 0
                delegate: Item {
                    id: gdlg
                required property var modelData
                    required property int index
                    width: grid.cellWidth
                    height: grid.cellHeight
                    Rectangle {
                        anchors.fill: parent
                        anchors.margins: 2
                        radius: Theme.radius.card
                        color: gdlg.index === root.currentIndex ? Qt.rgba(1, 1, 1, 0.18) : (cellMouse.containsMouse ? Qt.rgba(1, 1, 1, 0.1) : "transparent")
                    }
                    Column {
                        anchors.centerIn: parent
                        spacing: 6
                        Image {
                            source: gdlg.modelData.iconUrl
                            sourceSize: Qt.size(96, 96)
                            width: 48; height: 48
                            anchors.horizontalCenter: parent.horizontalCenter
                        }
                        Text {
                            width: grid.cellWidth - 8
                            horizontalAlignment: Text.AlignHCenter
                            elide: Text.ElideRight
                            text: gdlg.modelData.name
                            font.family: Theme.font.family
                            font.pixelSize: Theme.font.sizeXs
                            color: "white"
                        }
                    }
                    MouseArea {
                        id: cellMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        onClicked: root.launch(gdlg.modelData)
                    }
                }
            }
        }
    }

    Component.onCompleted: field.forceActiveFocus()
}
