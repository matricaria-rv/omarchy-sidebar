pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import "Navigation.js" as Navigation
import "GridLayout.js" as GridLayout

PanelWindow {
    id: panel
    required property var controller
    readonly property var a: controller.appearance
    readonly property var b: controller.behavior
    readonly property string side: a.side || "right"
    readonly property bool sideways: GridLayout.horizontal(side)
    readonly property var viewSize: GridLayout.dimensions(a.columns||3,a.rows||12,sideways)
    readonly property real pitch: (a.iconSize||48)+(a.spacing||0)
    readonly property real pad: (a.spacing||0)+(a.borderWidth===undefined?1:a.borderWidth)
    readonly property bool multiplePages: !!controller.config && controller.config.pages.length>1
    readonly property real pageReserve: multiplePages ? (sideways ? 160 : 28) : 0
    readonly property real footer: (sideways ? 100 : 24)+pageReserve
    readonly property real blockSpacing: a.blockSpacing===undefined ? 48 : a.blockSpacing
    readonly property var gridExtent: GridLayout.extent(a.columns||3,a.rows||12,sideways,pitch,a.spacing||0,blockSpacing,controller.separators)
    readonly property real gridWidth: gridExtent.width
    readonly property real gridHeight: gridExtent.height
    readonly property real crossSize: (sideways ? gridHeight : gridWidth)+2*pad
    readonly property var monitor: Hyprland.monitorFor(screen)
    readonly property bool blocked: !controller.ready || !!(b.blockFullscreen && monitor && monitor.activeWorkspace && monitor.activeWorkspace.hasFullscreen)
    readonly property bool opened: !!screen && controller.mode!=="hidden" && controller.activeScreen===screen.name && !blocked
    readonly property real availableLength: sideways ? width : height
    readonly property real surfaceLength: GridLayout.length(availableLength,(sideways?gridWidth:gridHeight)+2*pad+footer,a.lengthMode||"full",a.lengthPercent||70)
    readonly property real lengthOffset: GridLayout.offset(availableLength,surfaceLength,a.alignment||"center")
    readonly property real activationStart: (b.activationFollowsPanel!==false ? lengthOffset : 0)+(b.activationFollowsPanel!==false ? surfaceLength : availableLength)*(b.edgeStart||0)/100
    readonly property real activationLength: (b.activationFollowsPanel!==false ? surfaceLength : availableLength)*((b.edgeEnd||100)-(b.edgeStart||0))/100
    property real reveal: opened ? 1 : 0
    Behavior on reveal { enabled: panel.controller.ready; NumberAnimation { duration: panel.b.animationDuration||0; easing.type: Easing.OutCubic } }
    anchors { top: !panel.sideways || panel.side==="top"; bottom: !panel.sideways || panel.side==="bottom"; left: panel.sideways || panel.side==="left"; right: panel.sideways || panel.side==="right" }
    implicitWidth: sideways ? 1 : Math.min(screen?screen.width:crossSize,crossSize)
    implicitHeight: sideways ? Math.min(screen?screen.height:crossSize,crossSize) : 1
    color: "transparent"
    exclusionMode: ExclusionMode.Normal
    exclusiveZone: 0
    WlrLayershell.namespace: "omarchy-sidebar"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: opened && controller.mode==="keyboard" ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    mask: Region {
        x: panel.opened ? surface.x : panel.sideways ? panel.activationStart : panel.side==="left" ? 0 : panel.width-(panel.b.edgeWidth||2)
        y: panel.opened ? surface.y : !panel.sideways ? panel.activationStart : panel.side==="top" ? 0 : panel.height-(panel.b.edgeWidth||2)
        width: panel.blocked ? 0 : panel.opened ? surface.width : panel.sideways ? panel.activationLength : (panel.b.edgeWidth||2)
        height: panel.blocked ? 0 : panel.opened ? surface.height : panel.sideways ? (panel.b.edgeWidth||2) : panel.activationLength
    }
    Timer { id: openTimer; interval: panel.b.openDelay||0; onTriggered: { if(panel.screen && hover.hovered && !panel.blocked && panel.controller.mode!=="keyboard") { panel.controller.activeScreen=panel.screen.name; panel.controller.mode="mouse"; } } }
    Timer { id: hideTimer; interval: panel.b.hideDelay||0; onTriggered: { if(panel.controller.mode==="mouse" && panel.screen && panel.controller.activeScreen===panel.screen.name && !hover.hovered && !badge.hovered) panel.controller.close(); } }
    HoverHandler {
        id: hover
        onHoveredChanged: {
            if(hovered) { hideTimer.stop(); if(!panel.opened && panel.controller.mode!=="keyboard") openTimer.restart(); }
            else { openTimer.stop(); if(panel.controller.mode==="mouse") hideTimer.restart(); }
        }
    }
    Connections { target: badge; function onHoveredChanged() { if(badge.hovered) hideTimer.stop(); else if(panel.controller.mode==="mouse") hideTimer.restart(); } }
    onBlockedChanged: { if(blocked && screen && controller.activeScreen===screen.name) controller.close(); }
    function scrollSelected() {
        if(!opened || controller.mode!=="keyboard") return;
        const item=panel.controller.items[panel.controller.selected];
        const view=gridScroll.contentItem as Flickable;
        if(!item || !view) return;
        const pos=GridLayout.pixel(item.row,item.column,panel.a.columns||3,panel.sideways,panel.pitch,panel.a.spacing||0,panel.blockSpacing,panel.controller.separators);
        const x=pos.x, y=pos.y;
        if(x<view.contentX) view.contentX=x;
        else if(x+(panel.a.iconSize||48)>view.contentX+gridScroll.availableWidth) view.contentX=Math.max(0,x+(panel.a.iconSize||48)-gridScroll.availableWidth);
        if(y<view.contentY) view.contentY=y;
        else if(y+(panel.a.iconSize||48)>view.contentY+gridScroll.availableHeight) view.contentY=Math.max(0,y+(panel.a.iconSize||48)-gridScroll.availableHeight);
    }
    onOpenedChanged: { if(opened) Qt.callLater(panel.scrollSelected); }
    onSideChanged: { if(opened) Qt.callLater(panel.scrollSelected); }
    onWidthChanged: { if(opened) Qt.callLater(panel.scrollSelected); }
    onHeightChanged: { if(opened) Qt.callLater(panel.scrollSelected); }
    Connections {
        target:panel.controller
        function onSelectedChanged(){panel.scrollSelected();}
        function onActivePageIdChanged(){const view=gridScroll.contentItem as Flickable;if(view){view.contentX=0;view.contentY=0;}Qt.callLater(panel.scrollSelected);}
    }
    Rectangle {
        id: surface
        width: panel.sideways ? panel.surfaceLength : panel.width
        height: panel.sideways ? panel.height : panel.surfaceLength
        x: panel.sideways ? panel.lengthOffset : panel.side==="right" ? width*(1-panel.reveal) : -width*(1-panel.reveal)
        y: !panel.sideways ? panel.lengthOffset : panel.side==="bottom" ? height*(1-panel.reveal) : -height*(1-panel.reveal)
        color: Qt.rgba(panel.controller.background.r,panel.controller.background.g,panel.controller.background.b,panel.controller.surfaceOpacity)
        radius: panel.controller.surfaceRadius
        border.color: panel.controller.surfaceBorderColor; border.width: panel.controller.surfaceBorderWidth
        FocusScope {
            anchors.fill: parent
            focus: panel.opened && panel.controller.mode==="keyboard"
            onFocusChanged: { if(focus) forceActiveFocus(); }
            Keys.onPressed: event => {
                const dx=event.key===Qt.Key_Left?-1:event.key===Qt.Key_Right?1:0;
                const dy=event.key===Qt.Key_Up?-1:event.key===Qt.Key_Down?1:0;
                if(dx||dy) panel.controller.selected=Navigation.next(panel.controller.visualItems,panel.controller.selected,dx,dy,panel.viewSize.columns,panel.viewSize.rows);
                else if(event.key===Qt.Key_Return || event.key===Qt.Key_Enter) panel.controller.launch(panel.controller.selected,!!(event.modifiers & Qt.ShiftModifier));
                else if(event.key===Qt.Key_PageUp) panel.controller.nextPage(-1);
                else if(event.key===Qt.Key_PageDown) panel.controller.nextPage(1);
                else if(event.key===Qt.Key_Escape) panel.controller.close();
                else return;
                event.accepted=true;
            }
            ScrollView {
                id: gridScroll
                anchors.fill: parent; anchors.margins: panel.pad
                anchors.bottomMargin: panel.pad+(panel.sideways?0:panel.footer)
                anchors.rightMargin: panel.pad+(panel.sideways?panel.footer:0)
                clip: true; activeFocusOnTab: false; focusPolicy: Qt.NoFocus
                contentWidth: Math.max(availableWidth,panel.gridWidth)
                contentHeight: panel.gridHeight
                Flickable {
                    id:gridViewport;clip:true;boundsBehavior:Flickable.StopAtBounds
                    contentWidth:gridScroll.contentWidth;contentHeight:gridScroll.contentHeight
                    GridWheelHandler { viewport:gridViewport; scrollView: gridScroll; sideways: panel.sideways; step: panel.pitch; onPageStep: delta => panel.controller.nextPage(delta) }
                    Item {
                        implicitWidth: gridScroll.contentWidth; implicitHeight: panel.gridHeight
                        Repeater {
                            model: panel.controller.visibleEntries
                            delegate: Item {
                                id: cell
                                required property var modelData
                                readonly property int sourceIndex: modelData.sourceIndex
                                readonly property var entry: modelData.entry
                                readonly property var pos: GridLayout.pixel(entry.row,entry.column,panel.a.columns||3,panel.sideways,panel.pitch,panel.a.spacing||0,panel.blockSpacing,panel.controller.separators)
                                x: pos.x; y: pos.y
                                width: panel.a.iconSize||48; height: width
                                RunningIndicator {
                                    anchors.fill:parent;iconSize:cell.width;appearance:panel.a;themeAccent:panel.controller.accent
                                    running:panel.a.showRunning!==false && panel.controller.isRunning(cell.entry)
                                    hovered:hit.containsMouse
                                    selected:panel.controller.mode==="keyboard" && panel.controller.selected===cell.sourceIndex
                                }
                                AppIcon { anchors.fill: parent; anchors.margins: 2; entry: cell.entry; iconRoot: panel.controller.iconRoot }
                                Text { anchors.right: parent.right; anchors.top: parent.top; text: "!"; color: "#bd7777"; visible: panel.controller.isUnavailable(cell.entry) }
                                MouseArea { id: hit; anchors.fill: parent; hoverEnabled: true; onClicked: mouse => panel.controller.launch(cell.sourceIndex,!!(mouse.modifiers & Qt.ShiftModifier)) }
                                ToolTip.visible: hit.containsMouse; ToolTip.text: entry.name+(panel.controller.isUnavailable(cell.entry) ? " — недоступно" : "")
                            }
                        }
                        Repeater {
                            model: panel.controller.separators.concat(GridLayout.automatic(panel.controller.separators,panel.a.columns||3,panel.a.rows||12,panel.sideways,panel.a))
                            delegate: SeparatorLine { required property var modelData; entry: modelData; areaWidth: gridScroll.contentWidth; pitch: panel.pitch; gap: panel.a.spacing||0; columns: panel.a.columns||3; rows: panel.a.rows||12; sideways: panel.sideways; blockSpacing: panel.blockSpacing; foregroundColor: panel.controller.foreground; themeColor: panel.controller.separatorForeground; layoutSeparators:panel.controller.separators }
                        }
                    }
                }
            }
        }
        PageSwitcher {
            controller: panel.controller
            x: panel.sideways ? parent.width-panel.footer : panel.pad
            y: panel.sideways ? (parent.height-24)/2 : parent.height-panel.footer
            width: panel.sideways ? 150 : parent.width-2*panel.pad; height: panel.multiplePages ? 24 : 0
        }
        ErrorIndicator {
            id: badge
            controller: panel.controller; side: panel.side; active: panel.opened
            x: panel.sideways ? parent.width-100 : panel.pad
            y: panel.sideways ? (parent.height-height)/2 : parent.height-24
            width: panel.sideways ? 100-panel.pad : parent.width-2*panel.pad
            height: panel.sideways ? Math.min(20,parent.height-2*panel.pad) : 20
        }
    }
}
