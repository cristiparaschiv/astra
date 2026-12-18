import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.style

// Desktop background (plasmashell drew it before): the active theme's wallpaper.
PanelWindow {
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
}
