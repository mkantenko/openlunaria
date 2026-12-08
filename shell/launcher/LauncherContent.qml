pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls.Basic as C
import Lunaria.Ui

// "Index" launcher card (Figma 136:205). Plain Item so it can be previewed.
// `entries`: [{ name, genericName, comment, iconUrl, categories: [string], key }]
// Collapsed: search + "View all apps" row. Typing: result list. View all: category pills + grid.
Item {
    id: root

    property var entries: []
    property var searchFn: q => []   // keyword-aware search supplied by Launcher (Apps.search)
    property string query: ""
    property bool showAll: false
    property string category: ""     // "" = All, else a freedesktop main category
    property int currentIndex: 0

    signal launch(var entry)
    signal dismissed()

    readonly property int columns: 7
    readonly property var categoryList: [
        { label: "All Apps", id: "" },
        { label: "Productivity", id: "Office" },
        { label: "Developing", id: "Development" },
        { label: "Multimedia", id: "AudioVideo" },
        { label: "Games", id: "Game" },
        { label: "Social", id: "Network" },
        { label: "Utilities", id: "Utility" },
        { label: "System", id: "System" }
    ]
    readonly property bool searching: query.length > 0
    readonly property var shown: computeShown()
    readonly property int rowCount: searching ? shown.length : (showAll ? shown.length : 1)

    function computeShown() {
        const q = query.trim().toLowerCase()
        let out = []
        if (q.length > 0) return searchFn(q)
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

    // Geometry from Figma 695:248 (collapsed), 697:467 (results), 697:281 (all apps).
    readonly property int rowH: 45
    readonly property int rowGap: 7
    readonly property int gridH: 197
    readonly property int sidePad: searching || showAll ? 12 : 9
    readonly property int topPad: searching ? 13 : showAll ? 12 : 10
    readonly property int botPad: searching ? 11 : showAll ? 12 : 10
    readonly property int bodyHeight: searching ? Math.max(1, Math.min(shown.length, 5)) * (rowH + rowGap) - rowGap
                                      : showAll ? 27 + 10 + gridH
                                                : 1 + 30 + 14   // divider with 7px gaps, then the row
    readonly property int bodyGap: searching ? 11 : showAll ? 10 : 0

    implicitWidth: searching ? 404 : showAll ? 488 : 381
    implicitHeight: topPad + 41 + bodyGap + bodyHeight + botPad
    Behavior on implicitHeight { NumberAnimation { duration: Theme.motion.normal; easing.type: Theme.motion.easing } }
    Behavior on implicitWidth { NumberAnimation { duration: Theme.motion.normal; easing.type: Theme.motion.easing } }

    // Frosted dark card (#000 @0.56, white@0.42 inner stroke). The compositor blurs behind the surface.
    Rectangle {
        anchors.fill: parent
        radius: root.searching || root.showAll ? 22 : 19
        color: "#8F000000"
        clip: true
    }
    Rectangle {
        anchors.fill: parent
        radius: root.searching || root.showAll ? 22 : 19
        color: "transparent"
        border.width: 1.1
        border.color: Theme.colors.glassStroke
    }

    Column {
        x: root.sidePad
        y: root.topPad
        width: root.width - 2 * root.sidePad
        spacing: root.bodyGap

        LSearchField {
            id: field
            dark: true
            width: parent.width
            focus: true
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
        }

        // Collapsed: divider, then the "View all apps" row
        Column {
            visible: !root.searching && !root.showAll
            width: parent.width
            topPadding: 7
            spacing: 7
            Rectangle { width: parent.width; height: 1; color: "#40FFFFFF" }
            Rectangle {
                width: parent.width
                height: 30
                radius: 9
                color: allMouse.containsMouse ? "#1AFFFFFF" : "transparent"
                LIcon {
                    x: 11
                    anchors.verticalCenter: parent.verticalCenter
                    source: Qt.resolvedUrl("apps-grid.svg")   // Figma basil:apps-solid (3x3), opacity 0.7 baked in
                    size: 21
                    color: "white"
                }
                Text {
                    x: 11 + 21 + 8
                    anchors.verticalCenter: parent.verticalCenter
                    text: "View all apps"
                    font.family: Theme.font.family
                    font.pixelSize: 14
                    font.weight: Font.Normal
                    color: "#B3FFFFFF"
                }
                MouseArea {
                    id: allMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    onClicked: { root.showAll = true; root.currentIndex = 0; field.forceActiveFocus() }
                }
            }
        }

        // Search results
        ListView {
            id: results
            visible: root.searching
            width: parent.width
            height: root.bodyHeight
            spacing: root.rowGap
            interactive: contentHeight > height
            clip: true
            model: root.searching ? root.shown : []
            currentIndex: root.currentIndex
            highlightMoveDuration: 0
            delegate: Rectangle {
                id: rdlg
                required property var modelData
                required property int index
                readonly property bool current: index === root.currentIndex
                width: results.width
                height: root.rowH
                radius: 9
                color: current || rowMouse.containsMouse ? "#78FFFFFF" : "#4DFFFFFF"
                border.width: current ? 1.5 : 0.9
                border.color: current ? "#B3FFFFFF" : Theme.colors.glassStroke
                Image {
                    x: 8
                    anchors.verticalCenter: parent.verticalCenter
                    source: rdlg.modelData.iconUrl
                    sourceSize: Qt.size(52, 52)
                    width: 26; height: 26
                    smooth: true
                    mipmap: true
                }
                Column {
                    x: 41
                    width: parent.width - 41 - 8
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: -1
                    Text {
                        width: parent.width
                        elide: Text.ElideRight
                        text: rdlg.modelData.name
                        font.family: Theme.font.family
                        font.pixelSize: 13
                        font.weight: Font.Medium
                        color: "white"
                    }
                    Text {
                        width: parent.width
                        elide: Text.ElideRight
                        visible: text.length > 0
                        text: rdlg.modelData.genericName || ""
                        font.family: Theme.font.family
                        font.pixelSize: 11
                        font.weight: Font.Normal
                        color: "#80FFFFFF"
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
                font.pixelSize: 13
                font.weight: Font.Medium
                color: "#B3FFFFFF"
            }
        }

        // Category pills + grid
        Column {
            visible: root.showAll && !root.searching
            width: parent.width
            spacing: 10

            Flickable {
                width: parent.width
                height: 27
                contentWidth: pills.width
                clip: true
                interactive: contentWidth > width
                Row {
                    id: pills
                    spacing: 10
                    Repeater {
                        model: root.categoryList
                        delegate: Rectangle {
                            id: pdlg
                            required property var modelData
                            readonly property bool active: root.category === pdlg.modelData.id
                            height: 27
                            width: pillText.implicitWidth + 24
                            radius: 19
                            color: active ? "white" : "#4DFFFFFF"
                            border.width: active ? 0 : 0.8
                            border.color: "#80FFFFFF"
                            Text {
                                id: pillText
                                anchors.centerIn: parent
                                text: pdlg.modelData.label
                                font.family: Theme.font.family
                                font.pixelSize: 11
                                font.weight: Font.Medium
                                color: pdlg.active ? "#1E1E1E" : "white"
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
                height: root.gridH
                cellWidth: 65
                cellHeight: 85
                clip: true
                model: root.showAll && !root.searching ? root.shown : []
                currentIndex: root.currentIndex
                highlightMoveDuration: 0
                C.ScrollBar.vertical: C.ScrollBar {
                    policy: grid.contentHeight > grid.height ? C.ScrollBar.AlwaysOn : C.ScrollBar.AlwaysOff
                    contentItem: Rectangle {
                        implicitWidth: 4
                        radius: 2
                        color: "#E6FFFFFF"
                    }
                    background: null
                }
                delegate: Item {
                    id: gdlg
                    required property var modelData
                    required property int index
                    width: grid.cellWidth
                    height: grid.cellHeight
                    Rectangle {
                        x: -2; y: -4
                        width: 65; height: 83
                        radius: 9
                        color: gdlg.index === root.currentIndex ? "#2EFFFFFF" : (cellMouse.containsMouse ? "#1AFFFFFF" : "transparent")
                    }
                    Image {
                        x: 7
                        source: gdlg.modelData.iconUrl
                        sourceSize: Qt.size(96, 96)
                        width: 47; height: 47
                        smooth: true
                        mipmap: true
                    }
                    Text {
                        y: 50
                        width: 61
                        horizontalAlignment: Text.AlignHCenter
                        wrapMode: Text.Wrap
                        maximumLineCount: 2
                        elide: Text.ElideRight
                        text: gdlg.modelData.name
                        font.family: Theme.font.family
                        font.pixelSize: 10
                        font.weight: Font.Medium
                        color: "white"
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
