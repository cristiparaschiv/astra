import QtQuick
import org.kde.kirigami as Kirigami
import qs.style

// App in the launcher grid.
Rectangle {
    id: root
    required property var entry
    property bool current: false
    signal activated()
    width: 104; height: 96
    Accessible.role: Accessible.ListItem
    Accessible.ignored: !visible     // hidden (e.g. other page or layout): not announced
    Accessible.name: root.entry ? root.entry.name : ""
    Accessible.selected: root.current
    radius: Tokens.radiusMd
    color: current ? Tokens.surfaceRaised : (mouse.containsMouse ? Tokens.surfaceHover : "transparent")
    border.color: current ? Tokens.accent : "transparent"
    Kirigami.Icon {
        id: icon
        anchors.horizontalCenter: parent.horizontalCenter
        y: Tokens.spaceSm + 2
        width: 44; height: 44
        source: root.entry ? root.entry.icon : ""
        fallback: "application-x-executable"
    }
    Text {
        anchors { top: icon.bottom; topMargin: Tokens.spaceXs; left: parent.left; right: parent.right; leftMargin: Tokens.spaceXs; rightMargin: Tokens.spaceXs }
        text: root.entry ? root.entry.name : ""
        color: Tokens.text; font.pixelSize: Tokens.fontSm
        horizontalAlignment: Text.AlignHCenter
        wrapMode: Text.Wrap; maximumLineCount: 2; elide: Text.ElideRight
    }
    MouseArea { id: mouse; anchors.fill: parent; hoverEnabled: true; onClicked: root.activated() }
}
