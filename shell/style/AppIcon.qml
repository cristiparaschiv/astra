import QtQuick
import QtQuick.Effects
import org.kde.kirigami as Kirigami
import qs.services

// An application icon. With Appearance.iconStyle "tiles" every icon gets the same shape: a rounded-square
// plate, and the icon clipped to that shape. Icon themes that draw rounded squares (Colloid, WhiteSur) cover
// the plate exactly; round or odd-shaped icons — and apps the theme doesn't cover — sit on the plate,
// so a row of icons looks uniform. "natural" shows icons as the theme draws them.
Item {
    id: root
    property string source: ""
    property string fallback: "application-x-executable"
    readonly property bool tiles: Appearance.iconStyle === "tiles"
    readonly property real radius: width * 0.225          // close to a squircle at these sizes

    Rectangle {      // the plate
        visible: root.tiles
        anchors.fill: parent
        radius: root.radius
        gradient: Gradient {
            GradientStop { position: 0; color: Qt.lighter(Tokens.surfaceRaised, Tokens.dark ? 1.35 : 1.0) }
            GradientStop { position: 1; color: Tokens.surfaceRaised }
        }
        border.color: Tokens.border
    }

    // In tile mode the icon is enlarged slightly (themes leave ~6% margin around their artwork) so a theme's
    // own rounded square covers the plate exactly, then clipped to the plate's shape.
    property real tileZoom: 1.14

    Kirigami.Icon {
        id: icon
        anchors.centerIn: parent
        width: parent.width * (root.tiles ? root.tileZoom : 1); height: width
        roundToIconSize: false          // draw at the real size, not the nearest standard size (32 for 44)
        source: root.source
        fallback: root.fallback
        layer.enabled: root.tiles
        layer.smooth: true
        layer.effect: MultiEffect {
            maskEnabled: true
            maskSource: mask
            maskThresholdMin: 0.5
            maskSpreadAtMin: 1.0
        }
    }

    Item {           // the shape mask, in the icon's coordinates (it's larger than the plate in tile mode)
        id: mask
        width: icon.width; height: icon.height
        visible: false
        layer.enabled: true
        layer.smooth: true
        Rectangle {
            anchors.centerIn: parent
            width: root.width; height: root.height
            radius: root.radius
            antialiasing: true
        }
    }
}
