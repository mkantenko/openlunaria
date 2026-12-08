import QtQuick
import QtQuick.Window
import Lunaria.Ui

// Template: preview.sh substitutes the @...@ markers and runs the result.
// Loads the target QML, grabs it to a PNG, then exits.
Window {
    id: win
    visible: true
    width: Number("@W@")
    height: Number("@H@")
    color: Theme.colors.windowBg

    Loader {
        id: loader
        anchors.fill: parent
        source: "@SRC@"
        onStatusChanged: {
            if (status === Loader.Error) { console.error("preview: failed to load @SRC@"); Qt.exit(1) }
            if (status === Loader.Ready) grabTimer.start()
        }
    }
    Timer {
        id: grabTimer
        interval: 400
        onTriggered: loader.grabToImage(function (r) {
            if (!r.saveToFile("@OUT@")) { console.error("preview: save failed"); Qt.exit(1); return }
            Qt.quit()
        })
    }
}
