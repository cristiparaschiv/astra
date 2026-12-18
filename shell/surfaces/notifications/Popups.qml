import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.style
import qs.services

// Notification popups, top right below the panel. Hiding a popup keeps it in the center.
// Timeout: the app's expireTimeout, else 6 s; paused while hovered; critical ones stay.
PanelWindow {
    anchors { top: !DesktopLayout.panelAtBottom; bottom: DesktopLayout.panelAtBottom; right: true }
    margins { top: DesktopLayout.panelHeight + Tokens.spaceSm; bottom: DesktopLayout.panelHeight + Tokens.spaceSm; right: Tokens.spaceSm }
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "astra-notifications"
    exclusionMode: ExclusionMode.Ignore
    implicitWidth: 380
    implicitHeight: Math.max(1, column.implicitHeight)
    visible: Notifications.popups.length > 0 && !ShellState.popup
    color: "transparent"

    Column {
        id: column
        width: parent.width
        spacing: Tokens.spaceSm
        Repeater {
            model: Notifications.popups.slice(-3).reverse()   // newest on top, at most 3
            delegate: NotificationCard {
                id: card
                required property var modelData
                notification: modelData
                popup: true
                width: column.width
                Timer {
                    readonly property real seconds: card.notification.expireTimeout > 0 ? card.notification.expireTimeout : 6
                    interval: seconds * (seconds > 1000 ? 1 : 1000)   // tolerate ms or s
                    running: !card.hovered && !Notifications.isCritical(card.notification)
                    onTriggered: Notifications.hidePopup(card.notification)
                }
            }
        }
    }
}
