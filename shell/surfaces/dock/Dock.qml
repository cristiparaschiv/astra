import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.style
import qs.services

// Dock: pinned apps, then running apps that aren't pinned. Bottom edge (horizontal) or left/right (vertical).
PanelWindow {
    id: dock
    required property string screenName
    visible: DesktopLayout.dock
    readonly property string edge: DesktopLayout.dockEdge
    readonly property bool vertical: DesktopLayout.dockVertical
    readonly property int thickness: Tokens.dockIconSize + Tokens.spaceMd + Tokens.dockPadding * 2

    anchors { bottom: edge === "bottom"; left: edge === "left"; right: edge === "right" }
    exclusiveZone: thickness + Tokens.dockMargin
    // Room next to the pill for the tooltip: above a bottom dock, beside a side dock.
    implicitWidth: vertical ? thickness + Tokens.dockMargin + tooltip.width + 16 : Math.max(pill.width, tooltip.width) + 40
    implicitHeight: vertical ? pill.height + 40 : thickness + Tokens.dockMargin + 34
    color: "transparent"
    mask: Region { item: pill }                             // only the pill takes input
    BackgroundEffect.blurRegion: Region { item: Tokens.blur ? pill : null; radius: Tokens.radiusLg }

    property var hoveredItem: null
    // keep the tooltip out of the way while the menu is open
    readonly property bool menuOpen: ShellState.popup === "dockmenu" && ShellState.screenName === screenName

    Rectangle {
        id: tooltip
        visible: dock.hoveredItem !== null && !dock.menuOpen
        readonly property point at: dock.hoveredItem
            ? dock.hoveredItem.mapToItem(dock.contentItem, dock.hoveredItem.width / 2, dock.hoveredItem.height / 2)
            : Qt.point(0, 0)
        x: !dock.vertical ? Math.max(0, Math.min(dock.width - width, at.x - width / 2))
           : dock.edge === "left" ? pill.x + pill.width + 8 : pill.x - width - 8
        y: dock.vertical ? Math.max(0, Math.min(dock.height - height, at.y - height / 2)) : pill.y - height - 6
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
        // centred along the edge, Tokens.dockMargin away from it
        x: !dock.vertical ? (dock.width - width) / 2
           : dock.edge === "left" ? Tokens.dockMargin : dock.width - width - Tokens.dockMargin
        y: dock.vertical ? (dock.height - height) / 2 : dock.height - height - Tokens.dockMargin
        width: dock.vertical ? dock.thickness : grid.width + Tokens.dockPadding * 2
        height: dock.vertical ? grid.height + Tokens.dockPadding * 2 : dock.thickness
        radius: Tokens.radiusLg
        color: Tokens.surfaceGlass
        border.color: Tokens.border
        Behavior on width { enabled: !dock.vertical; NumberAnimation { duration: Tokens.motionNormal; easing.type: Easing.OutCubic } }
        Behavior on height { enabled: dock.vertical; NumberAnimation { duration: Tokens.motionNormal; easing.type: Easing.OutCubic } }

        Grid {
            id: grid
            anchors.centerIn: parent
            spacing: 2
            columns: dock.vertical ? 1 : Math.max(1, DockModel.items.length)
            Repeater {
                model: DockModel.items
                delegate: DockItem {
                    id: tile
                    required property var modelData
                    item: modelData
                    edge: dock.edge
                    onHoveredChanged: {
                        if (tile.hovered) dock.hoveredItem = tile;
                        else if (dock.hoveredItem === tile) dock.hoveredItem = null;
                    }
                    onMenuRequested: {
                        // Convert to screen coordinates: the dock window is centred along its edge.
                        const p = tile.mapToItem(dock.contentItem, tile.width / 2, tile.height / 2);
                        ShellState.openDockMenu(tile.item, (dock.screen.width - dock.width) / 2 + p.x, dock.screenName,
                                                (dock.screen.height - dock.height) / 2 + p.y);
                    }
                }
            }
        }
    }
}
