pragma Singleton
import QtQuick

// Lunaria design tokens (light theme). Names are a fixed contract; values are
// documented, with provenance, in docs/design-tokens.md. Values marked
// "estimated" there were not readable from Figma and need a re-check.
QtObject {
    component ColorsTokens: QtObject {
        readonly property color accent: "#007FFF"
        readonly property color accentText: "#FFFFFF"
        readonly property color windowBg: "#F5F8FB"
        readonly property color sidebarBg: "#F5F8FB"
        readonly property color surface: "#FFFFFF"
        readonly property color surfaceAlt: "#EDF4FA"
        readonly property color text: "#1B232B"
        readonly property color textMuted: "#6B7580"
        readonly property color divider: "#DDE5EC"
        readonly property color taskbarBg: "#2D3E4D"
        readonly property color taskbarText: "#FFFFFF"
        readonly property color panelBg: "#F5F8FB"
        readonly property color danger: "#FF3B30"
        readonly property color success: "#34C759"
        readonly property color warning: "#FF9500"
    }

    component RadiusTokens: QtObject {
        readonly property int window: 16
        readonly property int card: 12
        readonly property int control: 8
        readonly property int pill: 999
        readonly property int small: 6
    }

    component SpaceTokens: QtObject {
        readonly property int xs: 4
        readonly property int s: 8
        readonly property int m: 12
        readonly property int l: 16
        readonly property int xl: 24
    }

    component FontTokens: QtObject {
        readonly property string family: "Inter"
        readonly property string mono: "JetBrains Mono"
        readonly property int sizeXs: 11
        readonly property int sizeS: 12
        readonly property int sizeM: 14
        readonly property int sizeL: 18
        readonly property int sizeXl: 28
        readonly property int sizeClock: 64
    }

    component ShadowTokens: QtObject {
        readonly property color color: "#40000000"
        readonly property int radius: 32
        readonly property int offsetY: 8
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
    readonly property MotionTokens motion: MotionTokens {}
}
