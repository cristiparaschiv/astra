import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.services

// A card that drops down below the panel. Open state comes from ShellState.
// Usage: Popover { name: "x"; screen: s; anchors { top: true; right: true } ColumnLayout { ... } }
PanelWindow {
    id: root
    property string name: ""
    property int cardWidth: 380
    property bool alignRight: false          // else centred horizontally
    required property string screenName      // explicit: deriving it from `screen` loops on `visible`
    readonly property bool open: ShellState.popup === name && ShellState.screenName === screenName
    default property alias content: body.data

    visible: open || card.opacity > 0
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "astra-popover"
    WlrLayershell.keyboardFocus: open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    exclusionMode: ExclusionMode.Ignore
    // Opens from the panel: below a top bar, above a bottom taskbar.
    anchors { top: !DesktopLayout.panelAtBottom; bottom: DesktopLayout.panelAtBottom; right: alignRight }
    margins { top: DesktopLayout.panelHeight + Tokens.spaceSm; bottom: DesktopLayout.panelHeight + Tokens.spaceSm; right: Tokens.spaceSm; left: Tokens.spaceSm }
    implicitWidth: cardWidth
    // Keyboard: focus the first control when opened (Tab / Shift+Tab move, Esc closes).
    onOpenChanged: if (open) focusFirst.restart()
    Timer {
        id: focusFirst
        interval: 30
        onTriggered: { const first = body.nextItemInFocusChain(true); if (first) first.forceActiveFocus(); else body.forceActiveFocus(); }
    }
    implicitHeight: body.childrenRect.height + Tokens.spaceLg * 2
    color: "transparent"
    BackgroundEffect.blurRegion: Region { item: Tokens.blur && root.open ? card : null; radius: Tokens.radiusLg }

    Rectangle {
        id: card
        anchors.fill: parent
        radius: Tokens.radiusLg
        color: Tokens.blur ? Tokens.surfaceGlass : Tokens.surface
        border.color: Tokens.border
        opacity: root.open ? 1 : 0
        transform: Translate { y: root.open ? 0 : (DesktopLayout.panelAtBottom ? 8 : -8); Behavior on y { NumberAnimation { duration: Tokens.motionNormal; easing.type: Easing.OutCubic } } }
        Behavior on opacity { NumberAnimation { duration: Tokens.motionFast } }

        Item {
            id: body
            focus: true
            anchors { left: parent.left; right: parent.right; top: parent.top; margins: Tokens.spaceLg }
            height: childrenRect.height
            Keys.onEscapePressed: ShellState.close()
        }
    }
}
