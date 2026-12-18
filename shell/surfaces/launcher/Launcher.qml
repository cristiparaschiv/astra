import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import Quickshell.Wayland
import org.kde.kirigami as Kirigami
import qs.style
import qs.services

// App launcher: search field, recent apps, all apps; typing searches apps and settings.
// Keys: type to search · arrows move · Enter opens · Esc closes.
PanelWindow {
    id: launcher
    required property string screenName
    readonly property bool open: ShellState.popup === "launcher" && ShellState.screenName === screenName
    readonly property bool searching: search.text.trim() !== ""
    readonly property var results: Apps.search(search.text)
    property int resultIndex: 0

    visible: open || card.opacity > 0
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "astra-launcher"
    WlrLayershell.keyboardFocus: open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    exclusionMode: ExclusionMode.Ignore
    implicitWidth: 720
    implicitHeight: 580
    color: "transparent"
    BackgroundEffect.blurRegion: Region { item: Tokens.blur && launcher.open ? card : null; radius: Tokens.radiusLg }

    onOpenChanged: if (open) { search.text = ""; grid.currentIndex = 0; search.forceActiveFocus(); }
    onResultsChanged: resultIndex = 0

    function openEntry(e) { if (!e) return; ShellState.close(); Apps.launch(e.id); }
    function activateCurrent() {
        if (searching) { if (results.length > 0) openEntry(results[resultIndex].entry); }
        else if (grid.currentItem) openEntry(grid.currentItem.entry);
    }
    function move(dx, dy) {
        if (searching) {
            resultIndex = Math.max(0, Math.min(results.length - 1, resultIndex + dy));
            resultList.positionViewAtIndex(resultIndex, ListView.Contain);
        } else {
            if (dx < 0) grid.moveCurrentIndexLeft();
            if (dx > 0) grid.moveCurrentIndexRight();
            if (dy < 0) grid.moveCurrentIndexUp();
            if (dy > 0) grid.moveCurrentIndexDown();
        }
    }

    Rectangle {
        id: card
        anchors.fill: parent
        radius: Tokens.radiusLg
        color: Tokens.blur ? Tokens.surfaceGlass : Tokens.surface
        border.color: Tokens.border
        opacity: launcher.open ? 1 : 0
        scale: launcher.open ? 1 : 0.97
        Behavior on opacity { NumberAnimation { duration: Tokens.motionFast } }
        Behavior on scale { NumberAnimation { duration: Tokens.motionNormal; easing.type: Easing.OutCubic } }

        ColumnLayout {
            anchors { fill: parent; margins: Tokens.spaceLg }
            spacing: Tokens.spaceMd

            // Search field
            Rectangle {
                Layout.fillWidth: true
                implicitHeight: 44
                radius: Tokens.radiusMd
                color: Tokens.surfaceRaised
                border.color: search.activeFocus ? Tokens.accent : "transparent"
                RowLayout {
                    anchors { fill: parent; leftMargin: Tokens.spaceMd; rightMargin: Tokens.spaceMd }
                    spacing: Tokens.spaceSm
                    Kirigami.Icon { Layout.preferredWidth: 18; Layout.preferredHeight: 18; source: Tokens.symbolic("search"); fallback: "search"; isMask: true; color: Tokens.textMuted }
                    TextField {
                        id: search
                        Layout.fillWidth: true
                        placeholderText: qsTr("Search apps and settings")
                        placeholderTextColor: Tokens.textMuted
                        color: Tokens.text
                        font.pixelSize: Tokens.fontLg
                        background: null
                        Keys.onEscapePressed: ShellState.close()
                        Keys.onReturnPressed: launcher.activateCurrent()
                        Keys.onEnterPressed: launcher.activateCurrent()
                        Keys.onUpPressed: launcher.move(0, -1)
                        Keys.onDownPressed: launcher.move(0, 1)
                        Keys.onLeftPressed: e => { if (launcher.searching) e.accepted = false; else launcher.move(-1, 0); }
                        Keys.onRightPressed: e => { if (launcher.searching) e.accepted = false; else launcher.move(1, 0); }
                    }
                }
            }

            // Browse: recent + all apps
            ColumnLayout {
                visible: !launcher.searching
                Layout.fillWidth: true; Layout.fillHeight: true
                spacing: Tokens.spaceSm

                Text { visible: Apps.recent.length > 0; text: qsTr("Recent"); color: Tokens.textMuted; font.pixelSize: Tokens.fontSm; font.weight: Font.DemiBold }
                Row {
                    visible: Apps.recent.length > 0
                    spacing: Tokens.spaceXs
                    Repeater {
                        model: Apps.recent.slice(0, 6)
                        delegate: AppTile { required property var modelData; entry: modelData; onActivated: launcher.openEntry(entry) }
                    }
                }
                Text { text: qsTr("All apps"); color: Tokens.textMuted; font.pixelSize: Tokens.fontSm; font.weight: Font.DemiBold }
                GridView {
                    id: grid
                    Layout.fillWidth: true; Layout.fillHeight: true
                    clip: true
                    cellWidth: 108; cellHeight: 100
                    model: Apps.all
                    keyNavigationWraps: false
                    boundsBehavior: Flickable.StopAtBounds
                    ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }
                    delegate: AppTile {
                        required property var modelData
                        required property int index
                        entry: modelData
                        current: GridView.isCurrentItem
                        onActivated: launcher.openEntry(entry)
                    }
                }
            }

            // Search results
            ListView {
                id: resultList
                visible: launcher.searching
                Layout.fillWidth: true; Layout.fillHeight: true
                clip: true
                spacing: 2
                model: launcher.results
                boundsBehavior: Flickable.StopAtBounds
                section.property: "kind"
                section.delegate: Text {
                    required property string section
                    text: section === "app" ? "Apps" : "Settings"
                    color: Tokens.textMuted; font.pixelSize: Tokens.fontSm; font.weight: Font.DemiBold
                    topPadding: Tokens.spaceSm; bottomPadding: Tokens.spaceXs
                }
                delegate: Rectangle {
                    id: row
                    required property var modelData
                    required property int index
                    width: resultList.width
                    height: 48
                    Accessible.role: Accessible.ListItem
                    Accessible.ignored: !visible     // hidden (e.g. other page or layout): not announced
                    Accessible.name: row.modelData.entry.name
                    Accessible.description: row.modelData.kind === "setting" ? qsTr("Setting") : (row.modelData.entry.genericName || "")
                    Accessible.selected: index === launcher.resultIndex
                    radius: Tokens.radiusSm
                    color: index === launcher.resultIndex ? Tokens.surfaceRaised : (rowMouse.containsMouse ? Tokens.surfaceHover : "transparent")
                    border.color: index === launcher.resultIndex ? Tokens.accent : "transparent"
                    RowLayout {
                        anchors { fill: parent; leftMargin: Tokens.spaceSm; rightMargin: Tokens.spaceSm }
                        spacing: Tokens.spaceMd
                        Kirigami.Icon { Layout.preferredWidth: 32; Layout.preferredHeight: 32; source: row.modelData.entry.icon; fallback: "application-x-executable" }
                        ColumnLayout {
                            Layout.fillWidth: true; spacing: 0
                            Text { Layout.fillWidth: true; text: row.modelData.entry.name; color: Tokens.text; font.pixelSize: Tokens.fontMd; elide: Text.ElideRight }
                            Text {
                                Layout.fillWidth: true
                                text: row.modelData.entry.genericName || row.modelData.entry.comment || ""
                                visible: text !== ""
                                color: Tokens.textMuted; font.pixelSize: Tokens.fontSm; elide: Text.ElideRight
                            }
                        }
                    }
                    MouseArea {
                        id: rowMouse
                        anchors.fill: parent; hoverEnabled: true
                        onEntered: launcher.resultIndex = row.index
                        onClicked: launcher.openEntry(row.modelData.entry)
                    }
                }
            }
            Text {
                visible: launcher.searching && launcher.results.length === 0
                Layout.fillWidth: true; Layout.fillHeight: true
                horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter
                text: qsTr("No apps or settings match “%1”").arg(search.text.trim())
                color: Tokens.textMuted; font.pixelSize: Tokens.fontMd
            }
        }
    }
}
