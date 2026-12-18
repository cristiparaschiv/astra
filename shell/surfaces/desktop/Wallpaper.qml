import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.style
import qs.services

// Desktop background (plasmashell drew it before): the active theme's wallpaper.
PanelWindow {
    id: wall
    required property string screenName
    anchors { top: true; bottom: true; left: true; right: true }
    WlrLayershell.layer: WlrLayer.Background
    WlrLayershell.namespace: "astra-wallpaper"
    exclusionMode: ExclusionMode.Ignore
    color: Tokens.surface

    Image {
        anchors.fill: parent
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        sourceSize: Qt.size(width, height)
        source: "file://" + Tokens.wallpaper
    }
    MouseArea {   // right-click: desktop menu; any click closes open menus
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: m => {
            if (m.button === Qt.RightButton) ShellState.openDesktopMenu(m.x, m.y, wall.screenName);
            else ShellState.close();
        }
    }
}
