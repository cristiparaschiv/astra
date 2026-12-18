import QtQuick
import org.kde.kirigami as Kirigami
import qs.style
import qs.services

// One dock tile: a pinned app and/or a running app.
Item {
    id: root
    required property var item          // { id, pinned, entry, run }
    property int iconSize: Tokens.dockIconSize
    signal menuRequested()

    readonly property bool running: item.run !== null && item.run !== undefined
    readonly property bool active: running && item.run.active
    readonly property string name: item.entry ? item.entry.name : (running ? (item.run.appName || item.run.title) : item.id)
    readonly property bool hovered: mouse.containsMouse

    Accessible.role: Accessible.Button
    Accessible.ignored: !visible     // hidden (e.g. other page or layout): not announced
    Accessible.name: root.name + (root.running ? (root.active ? qsTr(", active") : qsTr(", running")) : "")
    Accessible.onPressAction: root.running ? Windows.activateApp(root.item.run) : Apps.launch(root.item.id)
    width: iconSize + Tokens.spaceSm
    height: iconSize + Tokens.spaceMd

    Rectangle {   // hover / active backdrop
        anchors.centerIn: icon
        width: root.iconSize + 6; height: width
        radius: Tokens.radiusMd
        color: root.hovered ? Tokens.surfaceHover : (root.active ? Tokens.surfaceRaised : "transparent")
        Behavior on color { ColorAnimation { duration: Tokens.motionFast } }
    }

    Kirigami.Icon {
        id: icon
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.verticalCenter: parent.verticalCenter
        anchors.verticalCenterOffset: -2
        width: root.iconSize; height: width
        source: root.item.entry ? root.item.entry.icon : (root.running ? root.item.run.icon : "application-x-executable")
        scale: mouse.pressed ? 0.9 : (root.hovered ? 1.08 : 1.0)
        Behavior on scale { NumberAnimation { duration: Tokens.motionFast; easing.type: Easing.OutCubic } }
    }

    Rectangle {   // running / active indicator
        visible: root.running
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 1
        width: root.active ? 16 : 5; height: 4; radius: 2
        color: root.active ? Tokens.accent : Tokens.textMuted
        Behavior on width { NumberAnimation { duration: Tokens.motionNormal; easing.type: Easing.OutCubic } }
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton
        onClicked: m => {
            if (m.button === Qt.RightButton) root.menuRequested();
            else if (m.button === Qt.MiddleButton || !root.running) Apps.launch(root.item.id);
            else Windows.activateApp(root.item.run);
        }
    }
}
