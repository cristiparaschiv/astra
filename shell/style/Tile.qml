import QtQuick
import QtQuick.Layouts
import org.kde.kirigami as Kirigami

// Quick-settings tile: main area toggles, optional chevron opens details.
// Keyboard: Enter/Space toggles, Right arrow opens details.
Rectangle {
    id: root
    property string icon: ""
    property string title: ""
    property string subtitle: ""
    property bool active: false
    property bool available: true
    property bool hasDetails: false
    signal toggled()
    signal details()

    readonly property color fg: active && available ? Tokens.textOnAccent : Tokens.text
    implicitHeight: 58
    radius: Tokens.radiusMd
    opacity: available ? 1 : 0.5
    color: active && available ? Tokens.accent : (main.containsMouse && available ? Tokens.surfaceHover : Tokens.surfaceRaised)
    Behavior on color { ColorAnimation { duration: Tokens.motionFast } }

    activeFocusOnTab: available
    Keys.onReturnPressed: root.toggled()
    Keys.onEnterPressed: root.toggled()
    Keys.onSpacePressed: root.toggled()
    Keys.onRightPressed: if (root.hasDetails) root.details()
    Accessible.role: Accessible.CheckBox
    Accessible.ignored: !visible     // hidden (e.g. other page or layout): not announced
    Accessible.name: root.title
    Accessible.description: root.subtitle + (root.hasDetails ? qsTr(". Press the right arrow for more options.") : "")
    Accessible.checkable: true
    Accessible.checked: root.active
    Accessible.onToggleAction: root.toggled()
    Accessible.onPressAction: root.toggled()

    RowLayout {
        anchors { fill: parent; leftMargin: Tokens.spaceMd; rightMargin: root.hasDetails ? 0 : Tokens.spaceMd }
        spacing: Tokens.spaceSm
        Kirigami.Icon {
            Layout.preferredWidth: 20; Layout.preferredHeight: 20
            source: Tokens.symbolic(root.icon); fallback: root.icon; isMask: true; color: root.fg
        }
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 0
            Text { Layout.fillWidth: true; text: root.title; color: root.fg; font.pixelSize: Tokens.fontMd; font.weight: Font.DemiBold; elide: Text.ElideRight }
            Text { Layout.fillWidth: true; text: root.subtitle; visible: text !== ""; color: root.fg; opacity: 0.8; font.pixelSize: Tokens.fontSm; elide: Text.ElideRight }
        }
        Item {
            visible: root.hasDetails
            Layout.preferredWidth: 34; Layout.fillHeight: true
            Rectangle { anchors { left: parent.left; verticalCenter: parent.verticalCenter } width: 1; height: parent.height * 0.5; color: root.fg; opacity: 0.25 }
            Kirigami.Icon { anchors.centerIn: parent; width: 16; height: 16; source: Tokens.symbolic("go-next"); fallback: "go-next"; isMask: true; color: root.fg }
            MouseArea { anchors.fill: parent; enabled: root.available; onClicked: root.details() }
        }
    }
    MouseArea {
        id: main
        anchors { fill: parent; rightMargin: root.hasDetails ? 34 : 0 }
        hoverEnabled: true
        enabled: root.available
        onClicked: root.toggled()
    }
    FocusRing {}
}
