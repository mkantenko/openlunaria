pragma ComponentBehavior: Bound
pragma Singleton
import QtQuick

// Lunaria design tokens. Names are a fixed contract; every value comes from the
// Figma file (spec dumps of the Files window 248:305, taskbar 248:283, control
// centre 278:6, dialogs 356:9 / 233:116). See docs/design-tokens.md.
// Figma px == logical px (the design canvas is 1824x1116).
QtObject {
    id: root

    // Bundled DM Sans (variable) and JetBrains Mono. FontLoader makes previews and
    // the session work even when fc-cache has not seen ~/.local/share/fonts.
    readonly property FontLoader _dmSans: FontLoader { source: Qt.resolvedUrl("../../../assets/fonts/DMSans-VF.ttf") }
    readonly property FontLoader _dmSansItalic: FontLoader { source: Qt.resolvedUrl("../../../assets/fonts/DMSans-Italic-VF.ttf") }

    component ColorsTokens: QtObject {
        // brand / state
        readonly property color accent: "#007FFF"
        readonly property color accentText: "#FFFFFF"
        readonly property color accentTop: "#60A5FF"        // primary button gradient, light UI
        readonly property color accentBottom: "#4781FF"
        readonly property color accentSysTop: "#21AAFF"     // primary button gradient, system dialogs
        readonly property color accentSysBottom: "#006FFF"
        readonly property color focusRing: "#009DFF"
        readonly property color danger: "#FF453A"
        readonly property color success: "#30D158"
        readonly property color warning: "#FF9F0A"

        // light app windows (Files 248:305)
        readonly property color windowBg: "#F5F8FB"         // sidebar and content panels
        readonly property color sidebarBg: "#F5F8FB"
        readonly property color panelBg: "#F5F8FB"
        readonly property color windowGlass: "#CCF6FBFF"    // #F6FBFF @0.80 frame behind the panels
        readonly property color dialogBg: "#F5F8FB"
        readonly property color surface: "#FFFFFF"          // title bar pills
        readonly property color surfaceAlt: "#1A1C1C1C"     // fields, hover: #1C1C1C @0.10
        readonly property color buttonNeutral: "#261C1C1C"  // Cancel: #1C1C1C @0.15
        readonly property color text: "#1C1C1C"
        readonly property color textMuted: "#801D1D1D"      // section headers: #1D1D1D @0.50
        readonly property color placeholder: "#BF1C1C1C"    // #1C1C1C @0.75
        readonly property color fileLabel: "#CC000000"      // #000 @0.80
        readonly property color divider: "#1F1C1C1C"
        readonly property color selectedStroke: "#4DFFFFFF" // selected sidebar row, #FFF @0.30
        readonly property color tagDotNone: "#261C1C1C"

        // dark glass system surfaces (taskbar, control centre, dialogs 356:9)
        readonly property color taskbarBg: "#B3000000"      // #000 @0.70 over background blur
        readonly property color taskbarText: "#FFFFFF"
        readonly property color glassDark: "#B3000000"
        readonly property color glassStroke: "#6BFFFFFF"    // #FFF @0.42
        readonly property color glassTile: "#4DFFFFFF"      // #FFF @0.30
        readonly property color glassTileStroke: "#40FFFFFF"// #FFF @0.25
        readonly property color glassTrack: "#6B000000"     // slider track #000 @0.42
        readonly property color onDark: "#FFFFFF"
        readonly property color onDarkMuted: "#BFFFFFFF"    // #FFF @0.75
        readonly property color knobStroke: "#E8F1FF"

        // tag colours (file labels and New Tag dialog)
        readonly property color tagRed: "#F32F23"
        readonly property color tagOrange: "#F38800"
        readonly property color tagYellow: "#F2BF00"
        readonly property color tagGreen: "#30D158"
        readonly property color tagBlue: "#0A84FF"
        readonly property color tagPurple: "#BF5AF2"
        readonly property color tagGray: "#B9B9B9"
    }

    component RadiusTokens: QtObject {
        readonly property int window: 29    // outer glass frame
        readonly property int panel: 24     // sidebar panel
        readonly property int content: 18   // content panel
        readonly property int card: 15
        readonly property int control: 9    // selected sidebar row
        readonly property int button: 12
        readonly property int field: 12
        readonly property int tile: 12      // control-centre tiles
        readonly property int taskbar: 23
        readonly property int dialog: 27
        readonly property int pill: 999
        readonly property int small: 6      // file thumbnails
    }

    component SpaceTokens: QtObject {
        readonly property int xs: 4
        readonly property int s: 8
        readonly property int m: 12
        readonly property int l: 16
        readonly property int xl: 24
        readonly property int framePad: 6       // gap between glass frame and panels
        readonly property int sidebarPad: 18    // inside sidebar panel
        readonly property int rowGap: 12        // icon to label in sidebar rows
    }

    component FontTokens: QtObject {
        readonly property string family: root._dmSans.status === FontLoader.Ready ? root._dmSans.name : "DM Sans"
        readonly property string mono: "JetBrains Mono"
        // Figma type scale
        readonly property int sizeXxs: 12
        readonly property int sizeXs: 14
        readonly property int sizeS: 18
        readonly property int sizeM: 21
        readonly property int sizeL: 22
        readonly property int sizeXl: 32
        readonly property int sizeClock: 131
        // weights: Medium is the default of the whole UI
        readonly property int weight: Font.Medium
        readonly property int weightRegular: Font.Normal
        readonly property int weightMedium: Font.Medium
        readonly property int weightStrong: Font.DemiBold
        readonly property int weightBold: Font.Bold
    }

    component ShadowTokens: QtObject {
        readonly property color color: "#21000000"      // window: #000 @0.13
        readonly property int radius: 68
        readonly property int offsetY: 0
        readonly property int spread: 2
        readonly property color panelColor: "#0D000000" // panels: #000 @0.05
        readonly property color glassColor: "#40000000" // taskbar / control centre: #000 @0.25
        readonly property int glassRadius: 9
        readonly property int glassOffsetY: 3
        readonly property int glassSpread: 2
    }

    component BlurTokens: QtObject {
        readonly property int radius: 12
        readonly property int dialogRadius: 68
    }

    component SizeTokens: QtObject {
        readonly property int taskbarHeight: 82
        readonly property int taskbarMargin: 15
        readonly property int taskbarPad: 16
        readonly property int taskbarIcon: 57
        readonly property int taskbarIconGap: 22
        readonly property int titleBar: 44
        readonly property int titlePill: 44
        readonly property int iconSm: 22
        readonly property int iconMd: 27
        readonly property int iconLg: 32
        readonly property int sidebarWidth: 230
        readonly property int sidebarRow: 28
        readonly property int sidebarRowSelected: 40
        readonly property int thumb: 112
        readonly property int tile: 66
        readonly property int sliderTrack: 15
        readonly property int sliderKnob: 25
        readonly property int toggleW: 67
        readonly property int toggleH: 30
    }

    component MotionTokens: QtObject {
        readonly property int fast: 120
        readonly property int normal: 200
        readonly property int slow: 320
        readonly property int easing: Easing.OutCubic
    }

    readonly property ColorsTokens colors: ColorsTokens {}
    readonly property RadiusTokens radius: RadiusTokens {}
    readonly property SpaceTokens space: SpaceTokens {}
    readonly property FontTokens font: FontTokens {}
    readonly property ShadowTokens shadow: ShadowTokens {}
    readonly property BlurTokens blur: BlurTokens {}
    readonly property SizeTokens size: SizeTokens {}
    readonly property MotionTokens motion: MotionTokens {}

    // assets directory relative to this module (repo layout), for icons used by controls
    readonly property url assets: Qt.resolvedUrl("../../../assets")
    function icon(name) { return assets + "/icons/ui/" + name + ".svg" }
}
