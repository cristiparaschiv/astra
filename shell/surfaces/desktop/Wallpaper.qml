import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.style

// Desktop background (plasmashell drew it before). TODO: wallpaper from Astra branding.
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
        source: "file:///usr/share/wallpapers/F45/contents/images/3840x2160.jxl"
    }
}
