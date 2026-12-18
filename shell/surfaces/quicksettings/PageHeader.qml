import QtQuick
import QtQuick.Layouts
import qs.style

// "‹ Title ........ [toggle]" header for a detail page.
RowLayout {
    id: root
    property string title: ""
    property bool showToggle: false
    property bool toggleOn: false
    signal back()
    signal toggle()
    spacing: Tokens.spaceSm
    IconButton { icon: "go-previous"; accessibleName: qsTr("Back"); onClicked: root.back() }
    Text { Layout.fillWidth: true; text: root.title; color: Tokens.text; font.pixelSize: Tokens.fontLg; font.weight: Font.DemiBold }
    Rectangle {   // switch
        visible: root.showToggle
        activeFocusOnTab: root.showToggle
        Keys.onSpacePressed: root.toggle()
        Keys.onReturnPressed: root.toggle()
        Accessible.role: Accessible.CheckBox
        Accessible.ignored: !visible     // hidden (e.g. other page or layout): not announced
        Accessible.name: root.title
        Accessible.checkable: true
        Accessible.checked: root.toggleOn
        Accessible.onToggleAction: root.toggle()
        FocusRing {}
        implicitWidth: 40; implicitHeight: 22; radius: 11
        color: root.toggleOn ? Tokens.accent : Tokens.surfaceHover
        Rectangle {
            width: 16; height: 16; radius: 8; y: 3
            x: root.toggleOn ? parent.width - width - 3 : 3
            color: root.toggleOn ? Tokens.textOnAccent : Tokens.text
            Behavior on x { NumberAnimation { duration: Tokens.motionFast } }
        }
        MouseArea { anchors.fill: parent; onClicked: root.toggle() }
    }
}
