pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import "BlockCarousel.js" as Blocks

PanelWindow {
    id:panel
    required property var controller
    readonly property var a:controller.appearance
    readonly property var b:controller.behavior
    readonly property string position:a.circularPosition||"center"
    readonly property var monitor:Hyprland.monitorFor(screen)
    readonly property bool blocked:!controller.ready || !!(b.blockFullscreen && monitor && monitor.activeWorkspace && monitor.activeWorkspace.hasFullscreen)
    visible:a.displayMode==="circular" && controller.mode!=="hidden" && !!screen && controller.activeScreen===screen.name && !blocked
    implicitWidth:Math.min(screen?screen.width:700,Blocks.preferredSize(a,controller.separators))
    implicitHeight:Math.min(screen?screen.height:700,Blocks.preferredSize(a,controller.separators))
    anchors {left:panel.position==="left";right:panel.position==="right";top:panel.position==="top";bottom:panel.position==="bottom"}
    exclusionMode:ExclusionMode.Normal
    exclusiveZone:0
    color:"transparent"
    WlrLayershell.namespace:"omarchy-sidebar-carousel"
    WlrLayershell.layer:WlrLayer.Overlay
    WlrLayershell.keyboardFocus:visible?WlrKeyboardFocus.Exclusive:WlrKeyboardFocus.None
    readonly property var view:carouselLoader.item as CarouselView
    readonly property var orbit:view?view.orbit:({x:0,y:0,radius:0})
    readonly property real outerRadius:view?view.circleGeometry.maskOuter:0
    readonly property real innerRadius:view && a.circularBackgroundShape==="ring"?view.circleGeometry.maskInner:0
    mask:Region {
        Region {
            x:panel.orbit.x-panel.outerRadius;y:panel.orbit.y-panel.outerRadius
            width:panel.outerRadius*2;height:width;shape:RegionShape.Ellipse
            Region {
                x:panel.orbit.x-panel.innerRadius;y:panel.orbit.y-panel.innerRadius
                width:panel.innerRadius*2;height:width;shape:RegionShape.Ellipse;intersection:Intersection.Subtract
            }
        }
        // Preserve the hero/name and the compact footer in a ring's clear center.
        Region {x:(panel.view?panel.view.heroCenter.x:0)-(panel.view?panel.view.heroSize:0)/2-20;y:(panel.view?panel.view.heroCenter.y:0)-(panel.view?panel.view.heroSize:0)/2;width:panel.view?panel.view.heroSize+40:0;height:panel.view?panel.view.heroSize+54:0}
        Region {x:pages.x;y:pages.y;width:pages.visible?pages.width:0;height:pages.height}
        Region {x:badge.x;y:badge.y;width:badge.visible?badge.width:0;height:badge.height}
    }
    onVisibleChanged:if(!visible)hideTimer.stop()
    onBlockedChanged:if(blocked && screen && controller.activeScreen===screen.name)controller.close()
    Timer {id:hideTimer;interval:panel.b.hideDelay||0;onTriggered:if(panel.controller.mode!=="hidden" && !hover.hovered && !badge.hovered)panel.controller.close()}
    HoverHandler {id:hover;onHoveredChanged:if(hovered)hideTimer.stop();else if(panel.controller.mode!=="hidden")hideTimer.restart()}
    Connections {target:badge;function onHoveredChanged(){if(badge.hovered)hideTimer.stop();else if(panel.controller.mode!=="hidden")hideTimer.restart();}}
    LauncherKeyScope {
        anchors.fill:parent;focus:panel.visible
        onFocusChanged:if(focus)forceActiveFocus()
        onMoveRequested:(dx,dy)=>carousel.move(dx,dy)
        onLaunchRequested:forceNew=>panel.controller.launch(panel.controller.selected,forceNew)
        onPageRequested:delta=>panel.controller.nextPage(delta)
        onCloseRequested:panel.controller.close()
        onInteracted:hideTimer.stop()
        Loader {
            anchors.fill:parent
            active:panel.visible
            sourceComponent:CarouselView {id:carouselView;controller:panel.controller;circular:true;onInteracted:hideTimer.stop()}
            id:carouselLoader
        }
    }
    // Keep delegates unloaded while hidden; forward only while the view exists.
    QtObject {id:carousel;function move(dx,dy){if(carouselLoader.item)(carouselLoader.item as CarouselView).move(dx,dy);}}
    PageSwitcher {id:pages;controller:panel.controller;x:8;y:parent.height-52;width:parent.width-16;height:24}
    ErrorIndicator {id:badge;controller:panel.controller;side:panel.position==="center"?"right":panel.position;active:panel.visible;x:8;y:parent.height-24;width:parent.width-16;height:20}
}
