pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Effects
import Lunaria.Ui

// Icon grid with the sample files from the Figma Files window (248:305). Thumbnails live
// in sample/. A tagged file shows a 13px tag dot before its name, an untagged one shows
// no dot. `fit` thumbnails are letterboxed, the rest are cropped to the 112px square.
Item {
    id: root
    property int current: 11   // highlighted tile, as in Figma
    readonly property var files: [
        { name: "DSC-1706162224.jpg", tag: "#F2BF00", img: "dsc.jpg" },
        { name: "annoncement", tag: "#F38800", img: "announcement.png", stretch: true, w: 110 },
        { name: "WWDC Bingo", tag: "#F32F23", img: "wwdc-bingo.png", fit: true },
        { name: "PXL-12031227.jpg", tag: "#F32F23", img: "bird.jpg", h: 117 },
        { name: "PXL-14071322.jpg", tag: "#F2BF00", img: "clouds.jpg", fit: true },
        { name: "PXL-15071227.jpg", tag: "#F2BF00", img: "church.jpg" },
        { name: "wallpaper.png", tag: "", img: "wallpaper.jpg", ghost: true },
        { name: "SevenDaysin SunnyJune.flac", tag: "", img: "music.png", fit: true },
        { name: "WWDC Bingo", tag: "#F32F23", img: "hills.jpg" },
        { name: "bestofameos-5_minutes", tag: "", img: "video.png", fit: true },
        { name: "PXL-14071322.jpg", tag: "#F2BF00", img: "box.png" },
        { name: "chrome.deb", tag: "", img: "chrome-deb.png" },
        { name: "WWDC Bingo", tag: "#F32F23", img: "wwdc-bingo.png", fit: true },
        { name: "PXL-14071322.jpg", tag: "#F2BF00", img: "clouds.jpg", fit: true },
        { name: "PXL-15071227.jpg", tag: "#F2BF00", img: "church.jpg" },
        { name: "SevenDaysin SunnyJune.flac", tag: "", img: "music.png", fit: true }
    ]

    GridView {
        id: grid
        x: 20
        y: 30
        width: 4 * cellWidth
        height: parent.height - 30
        cellWidth: 192.67
        cellHeight: 172.33
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        model: root.files
        delegate: Item {
            id: cell
            required property var modelData
            required property int index
            readonly property bool tagged: modelData.tag !== ""
            readonly property bool slot: tagged || modelData.ghost === true
            width: grid.cellWidth
            height: grid.cellHeight

            Rectangle {
                visible: root.current === cell.index || hover.hovered
                x: -12; y: -5
                width: 157; height: 157
                radius: Theme.radius.control
                gradient: Gradient {
                    GradientStop { position: 0; color: root.current === cell.index ? "#D1E8FC" : "#14000000" }
                    GradientStop { position: 1; color: root.current === cell.index ? "#CDE3F4" : "#14000000" }
                }
            }
            Image {
                id: thumb
                x: (145 - width) / 2
                width: cell.modelData.w ?? 112
                height: cell.modelData.h ?? 112
                source: Qt.resolvedUrl("sample/" + cell.modelData.img)
                fillMode: cell.modelData.stretch ? Image.Stretch
                    : cell.modelData.fit ? Image.PreserveAspectFit : Image.PreserveAspectCrop
                sourceSize: Qt.size(width * 2, height * 2)
                smooth: true
                mipmap: true
                // letterboxed images keep their own square corners; cropped ones get radius 6
                layer.enabled: !cell.modelData.fit && !cell.modelData.stretch
                layer.effect: MultiEffect {
                    maskEnabled: true
                    maskSource: mask
                }
            }
            Rectangle {
                id: mask
                x: thumb.x; y: thumb.y
                width: thumb.width; height: thumb.height
                radius: Theme.radius.small
                layer.enabled: true
                visible: false
            }
            Item {
                y: thumb.y + thumb.height + 10
                width: 145
                height: label.height
                Rectangle {
                    visible: cell.tagged
                    width: 13; height: 13; radius: 6.5
                    color: cell.tagged ? cell.modelData.tag : "transparent"
                }
                Text {
                    id: label
                    x: cell.slot ? 18 : 0
                    y: -5   // keeps the first line centred on the 13px dot
                    width: cell.slot ? 128 : 145
                    text: cell.modelData.name.replace(/^(PXL-\d+\.)(jpg)$/, "$1\n$2")   // Figma breaks before the extension
                    wrapMode: Text.WrapAtWordBoundaryOrAnywhere
                    lineHeightMode: Text.FixedHeight
                    lineHeight: 23   // DM Sans reports tall metrics; Figma pitch is 23px
                    font.family: Theme.font.family
                    font.pixelSize: Theme.font.sizeS
                    font.weight: Theme.font.weight
                    color: "#CC000000"
                }
            }
            HoverHandler { id: hover }
            TapHandler { onTapped: root.current = cell.index }
        }
    }
}
