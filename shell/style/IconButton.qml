import QtQuick
import org.kde.kirigami as Kirigami

// Icon-only button. `accessibleName` is what screen readers say — always set it.
Rectangle {
    id: root
    property string icon: ""
    property string accessibleName: ""
    property int iconSize: 18
    property color iconColor: Tokens.text
    property bool mask: true
    signal clicked()
    implicitWidth: 32; implicitHeight: 32
    radius: Tokens.radiusSm
    color: mouse.containsMouse ? Tokens.surfaceHover : "transparent"
    Behavior on color { ColorAnimation { duration: Tokens.motionFast } }

    activeFocusOnTab: true
    Keys.onReturnPressed: root.clicked()
    Keys.onEnterPressed: root.clicked()
    Keys.onSpacePressed: root.clicked()
    Accessible.role: Accessible.Button
    Accessible.ignored: !visible     // hidden (e.g. other page or layout): not announced
    Accessible.name: root.accessibleName
    Accessible.onPressAction: root.clicked()

    Kirigami.Icon {
        anchors.centerIn: parent
        width: root.iconSize; height: width
        source: Tokens.symbolic(root.icon); fallback: root.icon
        isMask: root.mask
        color: root.iconColor
    }
    MouseArea { id: mouse; anchors.fill: parent; hoverEnabled: true; onClicked: root.clicked() }
    FocusRing {}
}
