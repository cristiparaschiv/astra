import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.services

// Invisible full-screen layer under an open popover: a click anywhere else closes it.
PanelWindow {
    required property string screenName
    anchors { top: true; bottom: true; left: true; right: true }
    visible: ShellState.popup !== "" && ShellState.screenName === screenName
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.namespace: "astra-scrim"
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons; onClicked: ShellState.close() }
}
