import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.style
import qs.services

// Bottom dock: pinned apps, then running apps that aren't pinned.
PanelWindow {
    id: dock
    required property string screenName
    anchors { bottom: true }
    exclusiveZone: pill.height + Tokens.dockMargin
    implicitWidth: Math.max(pill.width, tooltip.width) + 40
    implicitHeight: pill.height + Tokens.dockMargin + 34   // room above the pill for the tooltip
    color: "transparent"
    mask: Region { item: pill }                             // only the pill takes input
    BackgroundEffect.blurRegion: Region { item: Tokens.blur ? pill : null; radius: Tokens.radiusLg }

    readonly property var items: {
        const running = Windows.apps;
        const pinned = Apps.pinned;
        const out = [];
        for (const id of pinned) {
            const entry = Apps.entry(id);
            const run = running.find(a => a.appId === id) || null;
            if (entry === null && run === null) continue;   // pinned app no longer installed
            out.push({ id: id, pinned: true, entry: entry, run: run });
        }
        for (const a of running)
            if (!pinned.includes(a.appId))
                out.push({ id: a.appId, pinned: false, entry: Apps.entry(a.appId), run: a });
        return out;
    }
    property var hoveredItem: null
    // keep the tooltip out of the way while the menu is open
    readonly property bool menuOpen: ShellState.popup === "dockmenu" && ShellState.screenName === screenName

    Rectangle {
        id: tooltip
        visible: dock.hoveredItem !== null && !dock.menuOpen
        x: dock.hoveredItem ? Math.max(0, Math.min(dock.width - width,
              dock.hoveredItem.mapToItem(dock.contentItem, dock.hoveredItem.width / 2, 0).x - width / 2)) : 0
        y: pill.y - height - 6
        width: tipText.implicitWidth + Tokens.spaceMd * 2
        height: tipText.implicitHeight + Tokens.spaceSm * 2
        radius: Tokens.radiusSm
        color: Tokens.surface
        border.color: Tokens.border
        Text {
            id: tipText
            anchors.centerIn: parent
            text: dock.hoveredItem ? dock.hoveredItem.name : ""
            color: Tokens.text
            font.pixelSize: Tokens.fontSm
        }
    }

    Rectangle {
        id: pill
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: Tokens.dockMargin
        width: row.width + Tokens.dockPadding * 2
        height: Tokens.dockIconSize + Tokens.spaceMd + Tokens.dockPadding * 2
        radius: Tokens.radiusLg
        color: Tokens.surfaceGlass
        border.color: Tokens.border
        Behavior on width { NumberAnimation { duration: Tokens.motionNormal; easing.type: Easing.OutCubic } }

        Row {
            id: row
            anchors.centerIn: parent
            spacing: 2
            Repeater {
                model: dock.items
                delegate: DockItem {
                    id: tile
                    required property var modelData
                    item: modelData
                    onHoveredChanged: {
                        if (tile.hovered) dock.hoveredItem = tile;
                        else if (dock.hoveredItem === tile) dock.hoveredItem = null;
                    }
                    onMenuRequested: {
                        // The dock window is centred on the screen; convert to screen x.
                        const local = tile.mapToItem(dock.contentItem, tile.width / 2, 0).x;
                        ShellState.openDockMenu(tile.item, (dock.screen.width - dock.width) / 2 + local, dock.screenName);
                    }
                }
            }
        }
    }
}
