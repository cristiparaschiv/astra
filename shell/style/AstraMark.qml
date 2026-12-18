import QtQuick
import QtQuick.Shapes

// Astra mark (placeholder until a designed logo exists): a four-pointed star on a crimson tile.
Rectangle {
    id: root
    property int size: 26
    property bool tile: true
    // The logo keeps the brand crimson whatever accent the user picks.
    readonly property color brand: Tokens.t.accent
    property color starColor: tile ? "#ffffff" : brand
    implicitWidth: size; implicitHeight: size
    radius: Math.round(size * 0.28)
    color: tile ? brand : "transparent"

    Shape {
        anchors.centerIn: parent
        width: root.size * 0.62; height: width
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            id: star
            fillColor: root.starColor
            strokeColor: "transparent"
            readonly property real w: root.size * 0.62
            readonly property real c: w / 2
            readonly property real k: w * 0.12     // waist of the star
            startX: star.c; startY: 0
            PathQuad { x: star.c * 2; y: star.c; controlX: star.c + star.k; controlY: star.c - star.k }
            PathQuad { x: star.c; y: star.c * 2; controlX: star.c + star.k; controlY: star.c + star.k }
            PathQuad { x: 0; y: star.c; controlX: star.c - star.k; controlY: star.c + star.k }
            PathQuad { x: star.c; y: 0; controlX: star.c - star.k; controlY: star.c - star.k }
        }
    }
}
