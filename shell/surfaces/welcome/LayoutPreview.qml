import QtQuick
import qs.style

// Miniature desktop showing a layout preset (used in the welcome screen).
Rectangle {
    id: root
    required property string layout          // astra | mac | windows
    property bool selected: false
    implicitWidth: 196; implicitHeight: 122
    radius: Tokens.radiusMd
    clip: true
    gradient: Gradient {
        GradientStop { position: 0; color: "#0b0b0d" }
        GradientStop { position: 1; color: "#3a0b13" }
    }
    border.width: selected ? 2 : 1
    border.color: selected ? Tokens.accent : Tokens.border

    readonly property bool taskbar: layout === "windows"

    // top bar
    Rectangle {
        visible: !root.taskbar
        width: parent.width; height: 12; color: "#e6141416"
        Rectangle { x: 6; y: 4; width: 22; height: 4; radius: 2; color: Tokens.textMuted }                 // Applications
        Rectangle {                                                                                       // clock
            x: root.layout === "astra" ? parent.width / 2 - 12 : parent.width - 30
            y: 4; width: 24; height: 4; radius: 2; color: Tokens.text
        }
        Rectangle { x: root.layout === "astra" ? parent.width - 22 : parent.width - 48; y: 4; width: 12; height: 4; radius: 2; color: Tokens.textMuted }
    }
    // dock
    Rectangle {
        visible: !root.taskbar
        anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 6 }
        width: 78; height: 16; radius: 6; color: "#e6141416"
        Row {
            anchors.centerIn: parent; spacing: 4
            Repeater { model: 5; delegate: Rectangle { width: 10; height: 10; radius: 3; color: index === 2 ? Tokens.accent : "#55555e" } }
        }
    }
    // taskbar
    Rectangle {
        visible: root.taskbar
        anchors.bottom: parent.bottom
        width: parent.width; height: 16; color: "#e6141416"
        Rectangle { x: 5; y: 3; width: 10; height: 10; radius: 3; color: Tokens.accent }                     // start
        Row {
            x: 20; y: 3; spacing: 3
            Repeater { model: 5; delegate: Rectangle { width: 10; height: 10; radius: 2; color: "#55555e" } }
        }
        Column {
            anchors { right: parent.right; rightMargin: 5; verticalCenter: parent.verticalCenter }
            spacing: 2
            Rectangle { width: 18; height: 3; radius: 1; color: Tokens.text }
            Rectangle { width: 18; height: 3; radius: 1; color: Tokens.textMuted }
        }
    }
    // a window
    Rectangle {
        x: 40; y: root.taskbar ? 18 : 26; width: 96; height: 58; radius: 4
        color: "#1f1f23"; border.color: "#2b2b31"
        Rectangle { width: parent.width; height: 8; radius: 4; color: "#141416" }
    }
}
