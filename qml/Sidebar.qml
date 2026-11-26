pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import "Navigation.js" as Navigation

PanelWindow {
    id: panel
    required property var controller
    readonly property var a: panel.controller.appearance
    readonly property var b: panel.controller.behavior
    readonly property var monitor: Hyprland.monitorFor(screen)
    readonly property bool blocked: !!(panel.b.blockFullscreen && monitor && monitor.activeWorkspace && monitor.activeWorkspace.hasFullscreen)
    readonly property bool opened: panel.controller.mode !== "hidden" && panel.controller.activeScreen === screen.name && !blocked
    anchors { top: true; bottom: true; right: true }
    implicitWidth: Math.min(screen.width, (panel.a.columns || 3) * ((panel.a.iconSize || 48) + (panel.a.spacing || 0)) + (panel.a.spacing || 0) + 12)
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.namespace: "omarchy-sidebar"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: opened && panel.controller.mode === "keyboard" ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    mask: Region {
        x: panel.opened ? 0 : panel.width - (panel.blocked ? 0 : (panel.b.edgeWidth || 2))
        y: panel.opened ? 0 : panel.height * (panel.b.edgeStart || 0) / 100
        width: panel.opened ? panel.width : (panel.blocked ? 0 : (panel.b.edgeWidth || 2))
        height: panel.opened ? panel.height : panel.height * ((panel.b.edgeEnd || 100) - (panel.b.edgeStart || 0)) / 100
    }
    Timer {
        id: openTimer; interval: panel.b.openDelay || 0
        onTriggered: { if (hover.hovered && !panel.blocked) { panel.controller.activeScreen = panel.screen.name; panel.controller.mode = "mouse"; } }
    }
    Timer { id: hideTimer; interval: panel.b.hideDelay || 0; onTriggered: { if (panel.controller.mode === "mouse" && !hover.hovered) panel.controller.close(); } }
    HoverHandler {
        id: hover
        onHoveredChanged: {
            if (hovered) { hideTimer.stop(); if (!panel.opened) openTimer.restart(); }
            else { openTimer.stop(); if (panel.controller.mode === "mouse") hideTimer.restart(); }
        }
    }
    Connections {
        target: panel.controller
        function onSelectedChanged() {
            const item = panel.controller.items[panel.controller.selected];
            if (!item || !gridScroll.contentItem) return;
            const top = item.row * (panel.a.iconSize + panel.a.spacing);
            const view = gridScroll.contentItem as Flickable;
            if (!view) return;
            const bottom = top + panel.a.iconSize;
            if (top < view.contentY) view.contentY = top;
            else if (bottom > view.contentY + gridScroll.availableHeight)
                view.contentY = Math.max(0, bottom - gridScroll.availableHeight);
        }
    }
    onBlockedChanged: { if (blocked && panel.controller.activeScreen === screen.name) panel.controller.close(); }
    Rectangle {
        id: surface
        width: panel.width; height: panel.height
        x: panel.opened ? 0 : width
        color: Qt.rgba(panel.controller.background.r, panel.controller.background.g, panel.controller.background.b, panel.a.opacity || 0.95)
        radius: panel.a.radius || 0
        Behavior on x { NumberAnimation { duration: panel.b.animationDuration || 0; easing.type: Easing.OutCubic } }
        border.color: panel.controller.accent; border.width: 1
        FocusScope {
            id: keyboard
            anchors.fill: parent
            focus: panel.opened && panel.controller.mode === "keyboard"
            onFocusChanged: { if (focus) forceActiveFocus(); }
            Keys.onPressed: event => {
                var dx = event.key === Qt.Key_Left ? -1 : event.key === Qt.Key_Right ? 1 : 0;
                var dy = event.key === Qt.Key_Up ? -1 : event.key === Qt.Key_Down ? 1 : 0;
                if (dx || dy) panel.controller.selected = Navigation.next(panel.controller.items, panel.controller.selected, dx, dy, panel.a.columns, panel.a.rows);
                else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) panel.controller.launch(panel.controller.selected);
                else if (event.key === Qt.Key_Escape) panel.controller.close();
                else return;
                event.accepted = true;
            }
            ScrollView {
                id: gridScroll
                anchors.fill: parent
                anchors.margins: panel.a.spacing || 0
                clip: true
                contentWidth: availableWidth
                Item {
                    implicitHeight: (panel.a.rows || 12) * ((panel.a.iconSize || 48) + (panel.a.spacing || 0))
                    Repeater {
                        model: panel.controller.items
                        delegate: Item {
                            id: iconCell
                            required property var modelData
                            required property int index
                            visible: modelData.row < panel.a.rows && modelData.column < panel.a.columns
                            x: modelData.column * (panel.a.iconSize + panel.a.spacing)
                            y: modelData.row * (panel.a.iconSize + panel.a.spacing)
                            width: panel.a.iconSize; height: panel.a.iconSize
                            Rectangle { anchors.fill: parent; radius: 8; color: panel.controller.accent; opacity: panel.controller.selected === iconCell.index && panel.controller.mode === "keyboard" ? 0.35 : 0 }
                            Image { anchors.fill: parent; anchors.margins: 2; source: Quickshell.iconPath(iconCell.modelData.icon || "application-x-executable", "application-x-executable"); fillMode: Image.PreserveAspectFit }
                            MouseArea { id: hit; anchors.fill: parent; hoverEnabled: true; onClicked: panel.controller.launch(iconCell.index) }
                            ToolTip.visible: hit.containsMouse
                            ToolTip.text: modelData.name
                        }
                    }
                }
            }
        }
    }
}
