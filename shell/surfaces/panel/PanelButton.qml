import QtQuick
import org.kde.kirigami as Kirigami
import qs.style
import qs.services

// Flat button for the panel: optional icon + optional label, hover highlight.
Rectangle {
    id: root
    property string icon: ""
    property string label: ""
    property bool highlighted: false
    property bool mask: true
    property int iconSize: 16
    property string accessibleName: label
    signal clicked()

    activeFocusOnTab: true
    Keys.onReturnPressed: root.clicked()
    Keys.onEnterPressed: root.clicked()
    Keys.onSpacePressed: root.clicked()
    Accessible.role: Accessible.Button
    Accessible.ignored: !visible     // hidden (e.g. other page or layout): not announced
    Accessible.name: root.accessibleName
    Accessible.onPressAction: root.clicked()

    implicitHeight: DesktopLayout.panelHeight - 8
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
            width: root.iconSize; height: root.iconSize
            anchors.verticalCenter: parent.verticalCenter
            color: root.highlighted ? Tokens.textOnAccent : Tokens.text
            isMask: root.mask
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
    FocusRing {}
}
