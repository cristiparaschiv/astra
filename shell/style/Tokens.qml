pragma Singleton
import QtQuick
import Quickshell
import qs.services

// Astra design tokens for the shell. Colours and shapes come from the active theme
// (style/Themes.qml, generated from design/themes.json); surfaces must use these, never literals.
Singleton {
    readonly property string chosenTheme: Appearance.theme !== "" && Themes.all[Appearance.theme] ? Appearance.theme : Themes.defaultTheme
    readonly property string themeKey: Appearance.highContrast ? "emberhc" : chosenTheme
    readonly property var t: Themes.all[themeKey]

    // colour
    readonly property color surface: t.surface
    readonly property color surfaceGlass: t.surfaceGlass
    readonly property color surfaceRaised: t.surfaceRaised
    readonly property color surfaceHover: t.surfaceHover
    readonly property color border: t.border
    readonly property color text: t.text
    readonly property color textMuted: t.textMuted
    readonly property bool dark: t.mode !== "light"
    // accent: the user's choice (Appearance.accent) in this theme's mode, else the theme's own
    readonly property var accentChoice: Appearance.accent !== "" ? Themes.accents.find(a => a.key === Appearance.accent) : null
    readonly property color accent: accentChoice ? accentChoice[t.mode] : t.accent
    readonly property color accentHover: accentChoice ? (dark ? Qt.lighter(accent, 1.15) : Qt.darker(accent, 1.12)) : t.accentHover
    readonly property color textOnAccent: t.textOnAccent
    readonly property bool blur: t.blur
    // Installed: /usr/share/astra/wallpapers (next to the shell). Dev: ASTRA_WALLPAPER_DIR (repo's branding/wallpapers).
    readonly property string wallpaperDir: Quickshell.env("ASTRA_WALLPAPER_DIR") || (Quickshell.shellDir + "/../wallpapers")
    readonly property string wallpaper: Appearance.wallpaper !== "" ? Appearance.wallpaper : wallpaperDir + "/" + t.wallpaper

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
    // Text size (Appearance › Text size) scales the shell's text; KDE apps get the same factor.
    readonly property real fontScale: Appearance.textScale
    readonly property int fontSm: Math.round(11 * fontScale)
    readonly property int fontMd: Math.round(13 * fontScale)
    readonly property int fontLg: Math.round(15 * fontScale)

    // motion (ms)
    readonly property int motionFast: Appearance.reduceMotion ? 0 : 120
    readonly property int motionNormal: Appearance.reduceMotion ? 0 : 200

    // Monochrome ("-symbolic") icon name for icons the shell recolours (Papirus's colour icons
    // flatten into blobs when masked). Use with `fallback: <plain name>`.
    function symbolic(name) { return !name || String(name).endsWith("-symbolic") || String(name).indexOf("/") >= 0 ? name : name + "-symbolic"; }

    // layout
    readonly property int panelHeight: 34
    readonly property int dockIconSize: 44
    readonly property int dockPadding: 8
    readonly property int dockMargin: 10
}
