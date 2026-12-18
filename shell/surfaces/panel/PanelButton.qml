import QtQuick
import org.kde.kirigami as Kirigami
import qs.style

// Flat button for the panel: optional icon + optional label, hover highlight.
Rectangle {
    id: root
    property string icon: ""
    property string label: ""
    property bool highlighted: false
    signal clicked()

    implicitHeight: Tokens.panelHeight - 8
    implicitWidth: row.implicitWidth + (label ? Tokens.spaceMd * 2 : Tokens.spaceSm * 2)
    radius: Tokens.radiusSm
    color: highlighted ? Tokens.accent : (mouse.containsMouse ? Tokens.surfaceHover : "transparent")
    Behavior on color { ColorAnimation { duration: Tokens.motionFast } }

    Row {
        id: row
        anchors.centerIn: parent
        spacing: Tokens.spaceSm
        Kirigami.Icon {
            visible: root.icon !== ""
            source: Tokens.symbolic(root.icon); fallback: root.icon
            width: 16; height: 16
            anchors.verticalCenter: parent.verticalCenter
            color: root.highlighted ? Tokens.textOnAccent : Tokens.text
            isMask: true
        }
        Text {
            visible: root.label !== ""
            text: root.label
            color: root.highlighted ? Tokens.textOnAccent : Tokens.text
            font.pixelSize: Tokens.fontMd
            anchors.verticalCenter: parent.verticalCenter
        }
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        onClicked: root.clicked()
    }
}
