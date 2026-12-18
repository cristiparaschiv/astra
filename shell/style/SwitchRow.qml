import QtQuick
import QtQuick.Layouts

// Label + description + switch. Keyboard: Enter/Space toggles. Screen readers: check box.
Rectangle {
    id: root
    property string title: ""
    property string description: ""
    property bool checked: false
    signal toggled()
    implicitHeight: Math.max(48, col.implicitHeight + Tokens.spaceSm * 2)
    radius: Tokens.radiusSm
    color: mouse.containsMouse ? Tokens.surfaceHover : "transparent"
    activeFocusOnTab: true
    Keys.onReturnPressed: root.toggled()
    Keys.onSpacePressed: root.toggled()
    Accessible.role: Accessible.CheckBox
    Accessible.ignored: !visible
    Accessible.name: root.title
    Accessible.description: root.description
    Accessible.checkable: true
    Accessible.checked: root.checked
    Accessible.onToggleAction: root.toggled()
    RowLayout {
        anchors { fill: parent; leftMargin: Tokens.spaceSm; rightMargin: Tokens.spaceSm }
        spacing: Tokens.spaceMd
        ColumnLayout {
            id: col
            Layout.fillWidth: true; spacing: 2
            Text { Layout.fillWidth: true; text: root.title; color: Tokens.text; font.pixelSize: Tokens.fontMd; font.weight: Font.DemiBold }
            Text { Layout.fillWidth: true; visible: text !== ""; text: root.description; color: Tokens.textMuted; font.pixelSize: Tokens.fontSm; wrapMode: Text.Wrap }
        }
        Rectangle {
            implicitWidth: 40; implicitHeight: 22; radius: 11
            color: root.checked ? Tokens.accent : Tokens.surfaceHover
            border.color: Tokens.border
            Rectangle {
                width: 16; height: 16; radius: 8; y: 3
                x: root.checked ? parent.width - width - 3 : 3
                color: root.checked ? Tokens.textOnAccent : Tokens.text
                Behavior on x { NumberAnimation { duration: Tokens.motionFast } }
            }
        }
    }
    MouseArea { id: mouse; anchors.fill: parent; hoverEnabled: true; onClicked: root.toggled() }
    FocusRing {}
}
