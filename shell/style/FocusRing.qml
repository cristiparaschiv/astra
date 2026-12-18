import QtQuick

// Keyboard focus indicator: an accent ring around the parent while it has active focus.
Rectangle {
    anchors.fill: parent
    anchors.margins: -3
    radius: (parent && parent.radius !== undefined ? parent.radius : Tokens.radiusSm) + 3
    color: "transparent"
    border.width: 2
    border.color: Tokens.text          // visible on accent-filled controls too
    visible: parent !== null && parent.activeFocus
    z: 100
}
