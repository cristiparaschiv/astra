import QtQuick

// Horizontal 0..1 slider in Astra style. Emits moved(v) on user interaction only.
Item {
    id: root
    property real value: 0
    signal moved(real v)
    implicitHeight: 24
    implicitWidth: 200

    Rectangle {
        id: track
        anchors.verticalCenter: parent.verticalCenter
        width: parent.width; height: 6; radius: 3
        color: Tokens.surfaceHover
        Rectangle { width: Math.max(height, track.width * root.value); height: parent.height; radius: 3; color: Tokens.accent }
    }
    Rectangle {
        x: Math.max(0, Math.min(root.width - width, root.width * root.value - width / 2))
        anchors.verticalCenter: parent.verticalCenter
        width: 16; height: 16; radius: 8
        color: Tokens.text
        scale: mouse.pressed ? 1.15 : 1
        Behavior on scale { NumberAnimation { duration: Tokens.motionFast } }
    }
    MouseArea {
        id: mouse
        anchors.fill: parent
        function update(x) { root.moved(Math.max(0, Math.min(1, x / root.width))); }
        onPressed: m => update(m.x)
        onPositionChanged: m => { if (pressed) update(m.x); }
        onWheel: w => root.moved(Math.max(0, Math.min(1, root.value + (w.angleDelta.y > 0 ? 0.05 : -0.05))))
    }
}
