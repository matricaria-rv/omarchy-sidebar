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
    readonly property bool blocked: !panel.controller.ready || !!(panel.b.blockFullscreen && monitor && monitor.activeWorkspace && monitor.activeWorkspace.hasFullscreen)
    readonly property bool opened: !!screen && panel.controller.mode !== "hidden" && panel.controller.activeScreen === screen.name && !blocked
    property real reveal: opened ? 1 : 0
    Behavior on reveal {
        enabled: panel.controller.ready
        NumberAnimation { duration: panel.b.animationDuration || 0; easing.type: Easing.OutCubic }
    }
    anchors { top: true; bottom: true; right: true }
    implicitWidth: Math.min(screen ? screen.width : 1, (panel.a.columns || 3) * ((panel.a.iconSize || 48) + (panel.a.spacing || 0)) + (panel.a.spacing || 0) + 12)
    color: "transparent"
    exclusionMode: ExclusionMode.Normal
    exclusiveZone: 0 // Respect other surfaces without reserving space for this sidebar.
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
        onTriggered: { if (panel.screen && hover.hovered && !panel.blocked && panel.controller.mode !== "keyboard") { panel.controller.activeScreen = panel.screen.name; panel.controller.mode = "mouse"; } }
    }
    Timer { id: hideTimer; interval: panel.b.hideDelay || 0; onTriggered: { if (panel.controller.mode === "mouse" && panel.screen && panel.controller.activeScreen === panel.screen.name && !hover.hovered) panel.controller.close(); } }
    HoverHandler {
        id: hover
        onHoveredChanged: {
            if (hovered) { hideTimer.stop(); if (!panel.opened && panel.controller.mode !== "keyboard") openTimer.restart(); }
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
            const left = item.column * (panel.a.iconSize + panel.a.spacing);
            const right = left + panel.a.iconSize;
            if (left < view.contentX) view.contentX = left;
            else if (right > view.contentX + gridScroll.availableWidth)
                view.contentX = Math.max(0, right - gridScroll.availableWidth);
            if (top < view.contentY) view.contentY = top;
            else if (bottom > view.contentY + gridScroll.availableHeight)
                view.contentY = Math.max(0, bottom - gridScroll.availableHeight);
        }
    }
    onBlockedChanged: { if (blocked && screen && panel.controller.activeScreen === screen.name) panel.controller.close(); }
    Rectangle {
        id: surface
        width: panel.width; height: panel.height
        x: width * (1 - panel.reveal)
        color: Qt.rgba(panel.controller.background.r, panel.controller.background.g, panel.controller.background.b, panel.controller.surfaceOpacity)
        radius: panel.controller.surfaceRadius
        border.color: panel.controller.surfaceBorderColor; border.width: panel.controller.surfaceBorderWidth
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
                activeFocusOnTab: false
                focusPolicy: Qt.NoFocus
                contentWidth: Math.max(availableWidth, (panel.a.columns || 3) * ((panel.a.iconSize || 48) + (panel.a.spacing || 0)) - (panel.a.spacing || 0))
                Item {
                    implicitWidth: gridScroll.contentWidth
                    implicitHeight: (panel.a.rows || 12) * ((panel.a.iconSize || 48) + (panel.a.spacing || 0))
                    Repeater {
                        model: panel.controller.items
                        delegate: Item {
                            id: iconCell
                            required property var modelData
                            required property int index
                            readonly property bool highlighted: hit.containsMouse || (panel.controller.mode === "keyboard" && panel.controller.selected === iconCell.index)
                            visible: modelData.row < panel.a.rows && modelData.column < panel.a.columns
                            x: modelData.column * (panel.a.iconSize + panel.a.spacing)
                            y: modelData.row * (panel.a.iconSize + panel.a.spacing)
                            width: panel.a.iconSize; height: panel.a.iconSize
                            Rectangle {
                                anchors.fill: parent
                                radius: 8
                                color: panel.controller.accent
                                opacity: iconCell.highlighted ? 0.35 : 0
                                Behavior on opacity { NumberAnimation { duration: 120; easing.type: Easing.InOutQuad } }
                            }
                            AppIcon { anchors.fill: parent; anchors.margins: 2; entry: iconCell.modelData; iconRoot: panel.controller.iconRoot }
                            MouseArea { id: hit; anchors.fill: parent; hoverEnabled: true; onClicked: panel.controller.launch(iconCell.index) }
                            ToolTip.visible: hit.containsMouse
                            ToolTip.text: modelData.name
                        }
                    }
                    Repeater {
                        model: panel.controller.separators
                        delegate: SeparatorLine {
                            required property var modelData
                            entry: modelData; areaWidth: gridScroll.contentWidth
                            pitch: panel.a.iconSize + panel.a.spacing; gap: panel.a.spacing
                            themeColor: panel.controller.separatorForeground
                        }
                    }
                }
            }
        }
        Label {
            anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: 8 }
            padding: 8; z: 2
            visible: panel.controller.error !== ""
            text: panel.controller.error
            color: panel.controller.foreground; wrapMode: Text.Wrap
            background: Rectangle { color: panel.controller.background; border.color: panel.controller.accent; radius: 4 }
        }
    }
}
