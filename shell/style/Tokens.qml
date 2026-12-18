pragma Singleton
import QtQuick
import Quickshell
import qs.services

// Astra design tokens for the shell. Colours and shapes come from the active theme
// (style/Themes.qml, generated from design/themes.json); surfaces must use these, never literals.
Singleton {
    readonly property string themeKey: Appearance.theme !== "" && Themes.all[Appearance.theme] ? Appearance.theme : Themes.defaultTheme
    readonly property var t: Themes.all[themeKey]

    // colour
    readonly property color surface: t.surface
    readonly property color surfaceGlass: t.surfaceGlass
    readonly property color surfaceRaised: t.surfaceRaised
    readonly property color surfaceHover: t.surfaceHover
    readonly property color border: t.border
    readonly property color text: t.text
    readonly property color textMuted: t.textMuted
    readonly property color accent: t.accent
    readonly property color accentHover: t.accentHover
    readonly property color textOnAccent: t.textOnAccent
    readonly property bool blur: t.blur
    readonly property string wallpaper: Quickshell.shellDir + "/../wallpapers/" + t.wallpaper

    // shape
    readonly property int radiusSm: t.radiusSm
    readonly property int radiusMd: t.radiusMd
    readonly property int radiusLg: t.radiusLg

    // spacing
    readonly property int spaceXs: 4
    readonly property int spaceSm: 8
    readonly property int spaceMd: 12
    readonly property int spaceLg: 16

    // type
    readonly property string fontFamily: Themes.uiFont
    readonly property int fontSm: 11
    readonly property int fontMd: 13
    readonly property int fontLg: 15

    // motion (ms)
    readonly property int motionFast: 120
    readonly property int motionNormal: 200

    // Monochrome ("-symbolic") icon name for icons the shell recolours (Papirus's colour icons
    // flatten into blobs when masked). Use with `fallback: <plain name>`.
    function symbolic(name) { return !name || String(name).endsWith("-symbolic") || String(name).indexOf("/") >= 0 ? name : name + "-symbolic"; }

    // layout
    readonly property int panelHeight: 34
    readonly property int dockIconSize: 44
    readonly property int dockPadding: 8
    readonly property int dockMargin: 10
}
