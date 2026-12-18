import QtQuick
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import qs.style

// Row in a quick-settings detail page. Keyboard: Enter/Space activates.
Rectangle {
    id: root
    property string icon: ""
    property string title: ""
    property string subtitle: ""
    property bool selected: false
    property string trailingIcon: ""
    signal clicked()
    implicitHeight: 44
    radius: Tokens.radiusSm
    color: mouse.containsMouse ? Tokens.surfaceHover : (selected ? Tokens.surfaceRaised : "transparent")

    activeFocusOnTab: true
    Keys.onReturnPressed: root.clicked()
    Keys.onEnterPressed: root.clicked()
    Keys.onSpacePressed: root.clicked()
    Accessible.role: Accessible.Button
    Accessible.ignored: !visible     // hidden (e.g. other page or layout): not announced
    Accessible.name: root.title
    Accessible.description: root.subtitle
    Accessible.checked: root.selected
    Accessible.onPressAction: root.clicked()

    RowLayout {
        anchors { fill: parent; leftMargin: Tokens.spaceSm; rightMargin: Tokens.spaceSm }
        spacing: Tokens.spaceSm
        Kirigami.Icon { Layout.preferredWidth: 18; Layout.preferredHeight: 18; source: Tokens.symbolic(root.icon); fallback: root.icon; isMask: true; color: root.selected ? Tokens.accent : Tokens.text }
        ColumnLayout {
            Layout.fillWidth: true; spacing: 0
            Text { Layout.fillWidth: true; text: root.title; color: Tokens.text; font.pixelSize: Tokens.fontMd; font.weight: root.selected ? Font.DemiBold : Font.Normal; elide: Text.ElideRight }
            Text { Layout.fillWidth: true; visible: text !== ""; text: root.subtitle; color: Tokens.textMuted; font.pixelSize: Tokens.fontSm; elide: Text.ElideRight }
        }
        Kirigami.Icon { visible: root.trailingIcon !== ""; Layout.preferredWidth: 14; Layout.preferredHeight: 14; source: Tokens.symbolic(root.trailingIcon); fallback: root.trailingIcon; isMask: true; color: Tokens.textMuted }
    }
    MouseArea { id: mouse; anchors.fill: parent; hoverEnabled: true; onClicked: root.clicked() }
    FocusRing {}
}
