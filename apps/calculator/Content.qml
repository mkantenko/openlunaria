pragma ComponentBehavior: Bound
import QtQuick
import Lunaria.Ui

// Calculator body (Figma 1173:4533): LCD display + 4x5 keypad, mouse and keyboard driven.
// Sized 366x488 (display 138 + gap 8 + keypad 342); the window frame supplies the surrounding padding.
Item {
    id: root
    implicitWidth: 366
    implicitHeight: 488
    focus: true

    // Left operand and pending operator ("" when none), the number being typed, and whether
    // `entry` shows a finished result (the next digit then starts a new number).
    property real acc: 0
    property string op: ""
    property string entry: "0"
    property bool fresh: true
    property bool error: false

    readonly property var opSymbol: ({ "+": "+", "-": "\u2212", "*": "\u00D7", "/": "\u00F7" })

    function format(v) {
        if (!isFinite(v)) return "Error"
        const s = String(Number(v.toPrecision(12)))
        return s.length > 14 ? v.toExponential(6) : s
    }
    function apply(a, o, b) {
        switch (o) {
        case "+": return a + b
        case "-": return a - b
        case "*": return a * b
        case "/": return a / b
        }
        return b
    }
    function reset() { acc = 0; op = ""; entry = "0"; fresh = true; error = false }
    function digit(d) {
        if (error) reset()
        if (fresh) { entry = d === "." ? "0." : d; fresh = false; return }
        if (d === "." && entry.indexOf(".") >= 0) return
        if (entry.replace(/[-.]/g, "").length >= 12) return
        entry = entry === "0" && d !== "." ? d : entry + d
    }
    function operator(o) {
        if (error) return
        if (op !== "" && !fresh) acc = apply(acc, op, Number(entry))
        else if (op === "") acc = Number(entry)
        op = o
        entry = format(acc)
        error = entry === "Error"
        fresh = true
    }
    function equals() {
        if (error || op === "") return
        const r = apply(acc, op, Number(entry))
        op = ""
        entry = format(r)
        error = entry === "Error"
        fresh = true
    }
    function backspace() {
        if (error) { reset(); return }
        if (fresh) return
        entry = entry.length > 1 && !(entry.length === 2 && entry[0] === "-") ? entry.slice(0, -1) : "0"
    }
    function negate() {
        if (error || entry === "0") return
        entry = entry[0] === "-" ? entry.slice(1) : "-" + entry
    }
    function press(k) {
        switch (k) {
        case "CE": entry = "0"; fresh = true; error = false; break
        case "C": reset(); break
        case "back": backspace(); break
        case "neg": negate(); break
        case "=": equals(); break
        case "+": case "-": case "*": case "/": operator(k); break
        default: digit(k)
        }
    }

    Keys.onPressed: event => {
        const t = event.text
        if (/^[0-9.]$/.test(t) || "+-*/".indexOf(t) >= 0 && t !== "") root.press(t)
        else if (t === ",") root.press(".")
        else if (t === "=" || event.key === Qt.Key_Return || event.key === Qt.Key_Enter) root.press("=")
        else if (event.key === Qt.Key_Backspace) root.press("back")
        else if (event.key === Qt.Key_Delete) root.press("CE")
        else if (event.key === Qt.Key_Escape) root.press("C")
        else return
        event.accepted = true
    }

    readonly property FontLoader _jersey: FontLoader { source: Qt.resolvedUrl("Jersey10-Regular.ttf") }
    readonly property string lcdFamily: _jersey.status === FontLoader.Ready ? _jersey.name : "Jersey 10"

    // k = what the key does (see press), t = text label, i = icon (UI icon name or icons/<file>),
    // s = icon box size
    readonly property var keys: [
        { k: "CE", i: "ce", s: 37 }, { k: "C", i: "c", s: 20 }, { k: "back", i: "fluent-backspace-16-filled", s: 36 }, { k: "/", i: "divide", s: 19 },
        { k: "7", t: "7" }, { k: "8", t: "8" }, { k: "9", t: "9" }, { k: "*", i: "fluent-emoji-high-contrast-cross-mark", s: 36 },
        { k: "4", t: "4" }, { k: "5", t: "5" }, { k: "6", t: "6" }, { k: "-", i: "minus", s: 16 },
        { k: "1", t: "1" }, { k: "2", t: "2" }, { k: "3", t: "3" }, { k: "+", i: "plus", s: 21 },
        { k: "neg", i: "ic-twotone-plus-minus-alt", s: 36 }, { k: "0", t: "0" }, { k: ".", i: "dot", s: 8 }, { k: "=", i: "equals", s: 19, eq: true }
    ]

    Rectangle {
        id: display
        width: parent.width
        height: 138
        radius: 15
        color: "#B3D8AC"
        Text {
            x: 17
            y: 10
            text: root.op === "" ? "" : root.format(root.acc) + root.opSymbol[root.op]
            font.family: root.lcdFamily
            font.pixelSize: 43
            color: "#0B2A05"
        }
        Text {
            anchors.right: parent.right
            anchors.rightMargin: 19
            y: 84
            text: root.entry
            font.family: root.lcdFamily
            font.pixelSize: 43
            color: "#0B2A05"
        }
    }

    Grid {
        id: pad
        y: display.height + 8
        width: parent.width
        columns: 4
        columnSpacing: 7
        rowSpacing: 8
        readonly property real cell: (width - 3 * columnSpacing) / 4
        Repeater {
            model: root.keys
            Rectangle {
                id: key
                required property var modelData
                required property int index
                width: pad.cell
                height: 62
                color: modelData.eq ? "#FF6B00" : "#382F2B"
                topLeftRadius: 15
                topRightRadius: 15
                bottomLeftRadius: index === 16 ? 25 : 15
                bottomRightRadius: index === 19 ? 25 : 15
                scale: area.pressed ? 0.96 : 1
                Behavior on scale { NumberAnimation { duration: Theme.motion.fast; easing.type: Theme.motion.easing } }
                Rectangle {
                    anchors.fill: parent
                    topLeftRadius: parent.topLeftRadius
                    topRightRadius: parent.topRightRadius
                    bottomLeftRadius: parent.bottomLeftRadius
                    bottomRightRadius: parent.bottomRightRadius
                    color: "white"
                    opacity: area.pressed ? 0.18 : area.containsMouse ? 0.08 : 0
                }
                Text {
                    visible: key.modelData.t !== undefined
                    anchors.centerIn: parent
                    text: key.modelData.t ?? ""
                    font.family: Theme.font.family
                    font.pixelSize: 31
                    font.weight: Theme.font.weightStrong
                    color: "white"
                }
                LIcon {
                    visible: key.modelData.i !== undefined
                    anchors.centerIn: parent
                    size: key.modelData.s ?? 22
                    source: {
                        const n = key.modelData.i ?? ""
                        if (n === "") return ""
                        return n.indexOf("-") >= 0 ? Theme.icon(n) : Qt.resolvedUrl("icons/" + n + ".svg")
                    }
                    color: "white"
                }
                MouseArea { id: area; anchors.fill: parent; hoverEnabled: true; onClicked: root.press(key.modelData.k) }
            }
        }
    }
}
