import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.style
import qs.services

// Notification popups, top right. MINIMAL until M2 (grouping, actions, center, DND).
PanelWindow {
    anchors { top: true; right: true }
    margins { top: Tokens.spaceSm; right: Tokens.spaceSm }
    WlrLayershell.layer: WlrLayer.Overlay
    exclusionMode: ExclusionMode.Normal
    implicitWidth: 360
    implicitHeight: Math.max(1, column.implicitHeight)
    visible: Notifications.list.values.length > 0
    color: "transparent"

    Column {
        id: column
        width: parent.width
        spacing: Tokens.spaceSm
        Repeater {
            model: Notifications.list
            delegate: Rectangle {
                id: card
                required property var modelData
                width: column.width
                height: content.implicitHeight + Tokens.spaceMd * 2
                radius: Tokens.radiusMd
                color: Tokens.surface
                border.color: Tokens.border
                Column {
                    id: content
                    anchors { left: parent.left; right: parent.right; top: parent.top; margins: Tokens.spaceMd }
                    spacing: 2
                    Text { text: card.modelData.appName; color: Tokens.textMuted; font.pixelSize: Tokens.fontSm }
                    Text { text: card.modelData.summary; color: Tokens.text; font.pixelSize: Tokens.fontMd; font.weight: Font.DemiBold; wrapMode: Text.Wrap; width: parent.width }
                    Text { text: card.modelData.body; visible: text !== ""; color: Tokens.textMuted; font.pixelSize: Tokens.fontMd; wrapMode: Text.Wrap; width: parent.width; textFormat: Text.StyledText }
                }
                MouseArea { anchors.fill: parent; onClicked: card.modelData.dismiss() }
                Timer { interval: 6000; running: true; onTriggered: card.modelData.expire() }
            }
        }
    }
}
