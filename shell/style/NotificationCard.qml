import QtQuick
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import qs.services

// One notification. Used for popups (with timeout) and in the notification center.
Rectangle {
    id: root
    required property var notification
    property real time: 0                  // arrival time (ms), shown in the center
    property bool popup: false
    readonly property bool hovered: hover.hovered
    readonly property var defaultAction: (notification.actions || []).find(a => a.identifier === "default") ?? null
    readonly property var buttons: (notification.actions || []).filter(a => a.identifier !== "default")

    implicitHeight: layout.implicitHeight + Tokens.spaceMd * 2
    activeFocusOnTab: !popup
    Keys.onDeletePressed: Notifications.dismiss(root.notification)
    Keys.onReturnPressed: if (root.defaultAction) { root.defaultAction.invoke(); Notifications.dismiss(root.notification); }
    Accessible.role: Accessible.AlertMessage
    Accessible.ignored: !visible     // hidden (e.g. other page or layout): not announced
    Accessible.name: root.notification.appName ? qsTr("%1: %2").arg(root.notification.appName).arg(root.notification.summary) : root.notification.summary
    Accessible.description: root.notification.body.replace(/<[^>]*>/g, "")
    FocusRing {}
    radius: Tokens.radiusMd
    color: popup ? Tokens.surface : Tokens.surfaceRaised
    border.color: popup ? Tokens.border : "transparent"
    border.width: Notifications.isCritical(notification) ? 2 : 1
    HoverHandler { id: hover }

    MouseArea {   // clicking the body runs the default action, if the app offered one
        anchors.fill: parent
        onClicked: {
            if (root.defaultAction) { root.defaultAction.invoke(); Notifications.dismiss(root.notification); }
            else if (root.popup) Notifications.hidePopup(root.notification);
        }
    }

    ColumnLayout {
        id: layout
        anchors { left: parent.left; right: parent.right; top: parent.top; margins: Tokens.spaceMd }
        spacing: Tokens.spaceXs

        RowLayout {
            Layout.fillWidth: true
            spacing: Tokens.spaceSm
            Kirigami.Icon {
                Layout.preferredWidth: 16; Layout.preferredHeight: 16
                source: root.notification.appIcon || "dialog-information"
            }
            Text {
                Layout.fillWidth: true
                text: root.notification.appName || qsTr("Notification")
                color: Tokens.textMuted; font.pixelSize: Tokens.fontSm; elide: Text.ElideRight
            }
            Text {
                visible: !root.popup && root.time > 0
                text: {
                    const d = new Date(root.time), now = new Date();
                    const sameDay = d.toDateString() === now.toDateString();
                    const yesterday = new Date(now.getTime() - 86400000).toDateString() === d.toDateString();
                    return sameDay ? Qt.formatTime(d, "HH:mm")
                         : yesterday ? qsTr("Yesterday %1").arg(Qt.formatTime(d, "HH:mm"))
                         : Qt.formatDate(d, "d MMM");
                }
                color: Tokens.textMuted; font.pixelSize: Tokens.fontSm
            }
            IconButton {
                implicitWidth: 22; implicitHeight: 22; iconSize: 12
                icon: "window-close"; iconColor: Tokens.textMuted; accessibleName: qsTr("Dismiss")
                onClicked: Notifications.dismiss(root.notification)
            }
        }
        RowLayout {
            Layout.fillWidth: true
            spacing: Tokens.spaceMd
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 2
                Text {
                    Layout.fillWidth: true
                    text: root.notification.summary
                    color: Tokens.text; font.pixelSize: Tokens.fontMd; font.weight: Font.DemiBold
                    wrapMode: Text.Wrap; maximumLineCount: 2; elide: Text.ElideRight
                }
                Text {
                    Layout.fillWidth: true
                    visible: text !== ""
                    text: root.notification.body
                    textFormat: Text.StyledText
                    color: Tokens.textMuted; font.pixelSize: Tokens.fontMd
                    wrapMode: Text.Wrap; maximumLineCount: root.popup ? 3 : 6; elide: Text.ElideRight
                }
            }
            Image {
                visible: (root.notification.image || "") !== ""
                Layout.preferredWidth: 48; Layout.preferredHeight: 48
                source: root.notification.image
                fillMode: Image.PreserveAspectCrop
                sourceSize: Qt.size(96, 96)
            }
        }
        Flow {   // action buttons
            Layout.fillWidth: true
            visible: root.buttons.length > 0
            spacing: Tokens.spaceXs
            Repeater {
                model: root.buttons
                delegate: Rectangle {
                    required property var modelData
                    width: label.implicitWidth + Tokens.spaceMd * 2; height: 28
                    radius: Tokens.radiusSm
                    color: actMouse.containsMouse ? Tokens.surfaceHover : (root.popup ? Tokens.surfaceRaised : Tokens.surface)
                    Text { id: label; anchors.centerIn: parent; text: parent.modelData.text; color: Tokens.text; font.pixelSize: Tokens.fontSm }
                    MouseArea {
                        id: actMouse
                        anchors.fill: parent; hoverEnabled: true
                        onClicked: { parent.modelData.invoke(); Notifications.dismiss(root.notification); }
                    }
                }
            }
        }
    }
}
