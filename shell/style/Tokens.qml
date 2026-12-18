pragma Singleton
import QtQuick
import Quickshell

// Astra design tokens — PLACEHOLDER values until the UX/UI spec (ARCHITECTURE §3.7).
// Will be generated from design/tokens.json. Surfaces must use these, never literals.
Singleton {
    // colour (dark)
    readonly property color surface:        "#1b1c22"
    readonly property color surfaceGlass:   "#cc1b1c22"
    readonly property color surfaceRaised:  "#2a2c36"
    readonly property color surfaceHover:   "#343745"
    readonly property color border:         "#2effffff"
    readonly property color text:           "#eceef4"
    readonly property color textMuted:      "#9aa0b0"
    readonly property color accent:         "#7aa2f7"
    readonly property color textOnAccent:       "#10131a"

    // shape and spacing
    readonly property int radiusSm: 6
    readonly property int radiusMd: 10
    readonly property int radiusLg: 18
    readonly property int spaceXs: 4
    readonly property int spaceSm: 8
    readonly property int spaceMd: 12
    readonly property int spaceLg: 16

    // type
    readonly property int fontSm: 11
    readonly property int fontMd: 13
    readonly property int fontLg: 15

    // motion (ms)
    readonly property int motionFast: 120
    readonly property int motionNormal: 200

    // layout
    readonly property int panelHeight: 34
    readonly property int dockIconSize: 44
    readonly property int dockPadding: 8
    readonly property int dockMargin: 10
}
