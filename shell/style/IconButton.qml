import QtQuick
import org.kde.kirigami as Kirigami

Rectangle {
    id: root
    property string icon: ""
    property int iconSize: 18
    property color iconColor: Tokens.text
    property bool mask: true
    signal clicked()
    implicitWidth: 32; implicitHeight: 32
    radius: Tokens.radiusSm
    color: mouse.containsMouse ? Tokens.surfaceHover : "transparent"
    Behavior on color { ColorAnimation { duration: Tokens.motionFast } }
    Kirigami.Icon {
        anchors.centerIn: parent
        width: root.iconSize; height: width
        source: Tokens.symbolic(root.icon); fallback: root.icon
        isMask: root.mask
        color: root.iconColor
    }
    MouseArea { id: mouse; anchors.fill: parent; hoverEnabled: true; onClicked: root.clicked() }
}
