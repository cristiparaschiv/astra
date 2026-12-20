import QtQuick
import org.kde.kirigami as Kirigami
import qs.style
import qs.services

// One dock tile: a pinned app and/or a running app.
Item {
    id: root
    required property var item          // { id, pinned, entry, run }
    property int iconSize: Tokens.dockIconSize
    property string edge: "bottom"          // which screen edge the dock is on: the running dot faces it
    readonly property bool vertical: edge !== "bottom"
    signal menuRequested()

    readonly property bool running: item.run !== null && item.run !== undefined
    readonly property bool active: running && item.run.active
    readonly property string name: item.entry ? item.entry.name : (running ? (item.run.appName || item.run.title) : item.id)
    readonly property bool hovered: mouse.containsMouse

    Accessible.role: Accessible.Button
    Accessible.ignored: !visible     // hidden (e.g. other page or layout): not announced
    Accessible.name: root.name + (root.running ? (root.active ? qsTr(", active") : qsTr(", running")) : "")
    Accessible.onPressAction: root.running ? Windows.activateApp(root.item.run) : Apps.launch(root.item.id)
    width: vertical ? iconSize + Tokens.spaceMd : iconSize + Tokens.spaceSm
    height: vertical ? iconSize + Tokens.spaceSm : iconSize + Tokens.spaceMd

    Rectangle {   // hover / active backdrop
        anchors.centerIn: icon
        width: root.iconSize + 6; height: width
        radius: Tokens.radiusMd
        color: root.hovered ? Tokens.surfaceHover : (root.active ? Tokens.surfaceRaised : "transparent")
        Behavior on color { ColorAnimation { duration: Tokens.motionFast } }
    }

    AppIcon {
        id: icon
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.verticalCenter: parent.verticalCenter
        anchors.verticalCenterOffset: root.vertical ? 0 : -2
        anchors.horizontalCenterOffset: root.edge === "left" ? 2 : root.edge === "right" ? -2 : 0
        width: root.iconSize; height: width
        source: root.item.entry ? root.item.entry.icon : (root.running ? root.item.run.icon : "application-x-executable")
        scale: mouse.pressed ? 0.9 : (root.hovered ? 1.08 : 1.0)
        Behavior on scale { NumberAnimation { duration: Tokens.motionFast; easing.type: Easing.OutCubic } }
    }

    Rectangle {   // running / active indicator, on the side facing the screen edge
        visible: root.running
        readonly property int len: root.active ? 16 : 5
        x: root.edge === "left" ? 1 : root.edge === "right" ? parent.width - width - 1 : (parent.width - width) / 2
        y: root.vertical ? (parent.height - height) / 2 : parent.height - height - 1
        width: root.vertical ? 4 : len; height: root.vertical ? len : 4; radius: 2
        color: root.active ? Tokens.accent : Tokens.textMuted
        Behavior on width { NumberAnimation { duration: Tokens.motionNormal; easing.type: Easing.OutCubic } }
        Behavior on height { NumberAnimation { duration: Tokens.motionNormal; easing.type: Easing.OutCubic } }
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
