import QtQuick

// Horizontal 0..1 slider in Astra style. Emits moved(v) on user interaction only.
// Keyboard: Left/Right ±5 %, Page Up/Down ±20 %, Home/End.
Item {
    id: root
    property real value: 0
    property string accessibleName: ""
    signal moved(real v)
    implicitHeight: 24
    implicitWidth: 200

    function nudge(d) { root.moved(Math.max(0, Math.min(1, root.value + d))); }
    activeFocusOnTab: true
    Keys.onLeftPressed: nudge(-0.05)
    Keys.onRightPressed: nudge(0.05)
    Keys.onPressed: e => {
        if (e.key === Qt.Key_PageUp) { nudge(0.2); e.accepted = true; }
        else if (e.key === Qt.Key_PageDown) { nudge(-0.2); e.accepted = true; }
        else if (e.key === Qt.Key_Home) { root.moved(0); e.accepted = true; }
        else if (e.key === Qt.Key_End) { root.moved(1); e.accepted = true; }
    }
    Accessible.role: Accessible.Slider
    Accessible.ignored: !visible     // hidden (e.g. other page or layout): not announced
    Accessible.name: root.accessibleName
    Accessible.description: Math.round(root.value * 100) + " %"
    Accessible.onIncreaseAction: nudge(0.05)
    Accessible.onDecreaseAction: nudge(-0.05)

    Rectangle {
        id: track
        anchors.verticalCenter: parent.verticalCenter
        width: parent.width; height: 6; radius: 3
        color: Tokens.surfaceHover
        Rectangle { width: Math.max(height, track.width * root.value); height: parent.height; radius: 3; color: Tokens.accent }
    }
    Rectangle {
        id: knob
        x: Math.max(0, Math.min(root.width - width, root.width * root.value - width / 2))
        anchors.verticalCenter: parent.verticalCenter
        width: 16; height: 16; radius: 8
        color: Tokens.text
        border.width: root.activeFocus ? 3 : 0
        border.color: Tokens.accent
        scale: mouse.pressed ? 1.15 : 1
        Behavior on scale { NumberAnimation { duration: Tokens.motionFast } }
    }
    MouseArea {
        id: mouse
        anchors.fill: parent
        function update(x) { root.forceActiveFocus(); root.moved(Math.max(0, Math.min(1, x / root.width))); }
        onPressed: m => update(m.x)
        onPositionChanged: m => { if (pressed) update(m.x); }
        onWheel: w => nudge(w.angleDelta.y > 0 ? 0.05 : -0.05)
    }
}
