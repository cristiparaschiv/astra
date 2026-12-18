import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import qs.style
import qs.services

// Notification center: history, Do Not Disturb, clear all. Opens from the clock.
Popover {
    id: center
    name: "notifications"
    onOpenChanged: if (open) Notifications.markSeen()
    alignRight: !DesktopLayout.clockCentered     // under/over the clock
    cardWidth: 400

    ColumnLayout {
        width: parent.width
        spacing: Tokens.spaceMd

        RowLayout {
            Layout.fillWidth: true
            Text { text: qsTr("Notifications"); color: Tokens.text; font.pixelSize: Tokens.fontLg; font.weight: Font.DemiBold; Layout.fillWidth: true }
            Rectangle {
                visible: Notifications.count > 0
                implicitWidth: clearLabel.implicitWidth + Tokens.spaceMd * 2; implicitHeight: 28
                radius: Tokens.radiusSm
                color: clearMouse.containsMouse ? Tokens.surfaceHover : Tokens.surfaceRaised
                Text { id: clearLabel; anchors.centerIn: parent; text: "Clear all"; color: Tokens.text; font.pixelSize: Tokens.fontSm }
                MouseArea { id: clearMouse; anchors.fill: parent; hoverEnabled: true; onClicked: Notifications.clearAll() }
            }
        }

        ScrollView {
            Layout.fillWidth: true
            Layout.preferredHeight: Math.min(list.implicitHeight, 460)
            visible: Notifications.count > 0
            clip: true
            ScrollBar.horizontal.policy: ScrollBar.AlwaysOff
            Column {
                id: list
                width: parent.width
                spacing: Tokens.spaceSm
                Repeater {
                    model: Notifications.history
                    delegate: NotificationCard {
                        required property var modelData
                        notification: modelData.notification
                        time: modelData.time
                        width: list.width
                    }
                }
            }
        }

        Text {
            visible: Notifications.count === 0
            Layout.fillWidth: true
            Layout.topMargin: Tokens.spaceLg; Layout.bottomMargin: Tokens.spaceLg
            horizontalAlignment: Text.AlignHCenter
            text: qsTr("No notifications")
            color: Tokens.textMuted; font.pixelSize: Tokens.fontMd
        }

        Tile {
            Layout.fillWidth: true
            icon: Notifications.dnd ? "notifications-disabled" : "notifications"
            title: qsTr("Do Not Disturb")
            subtitle: Notifications.dnd ? qsTr("On — only urgent notifications pop up") : qsTr("Off")
            active: Notifications.dnd
            onToggled: Notifications.dnd = !Notifications.dnd
        }
    }
}
