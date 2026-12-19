pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland

PanelWindow {
    id:panel
    required property var controller
    readonly property var a:controller.appearance
    readonly property var b:controller.behavior
    readonly property string position:a.circularPosition||"center"
    readonly property var monitor:Hyprland.monitorFor(screen)
    readonly property bool blocked:!controller.ready || !!(b.blockFullscreen && monitor && monitor.activeWorkspace && monitor.activeWorkspace.hasFullscreen)
    visible:a.displayMode==="circular" && controller.mode!=="hidden" && !!screen && controller.activeScreen===screen.name && !blocked
    implicitWidth:Math.min(screen?screen.width:700,(a.carouselRadius||180)*2+(a.carouselIconSize||48)*2+32)
    implicitHeight:Math.min(screen?screen.height:700,(a.carouselRadius||180)*2+(a.carouselIconSize||48)*2+64)
    anchors {left:panel.position==="left";right:panel.position==="right";top:panel.position==="top";bottom:panel.position==="bottom"}
    exclusionMode:ExclusionMode.Normal
    exclusiveZone:0
    color:"transparent"
    WlrLayershell.namespace:"omarchy-sidebar-carousel"
    WlrLayershell.layer:WlrLayer.Overlay
    WlrLayershell.keyboardFocus:visible && controller.mode==="keyboard"?WlrKeyboardFocus.Exclusive:WlrKeyboardFocus.None
    onVisibleChanged:{if(visible && controller.mode==="mouse" && !hover.hovered)hideTimer.restart();else if(!visible)hideTimer.stop();}
    onBlockedChanged:if(blocked && screen && controller.activeScreen===screen.name)controller.close()
    Timer {id:hideTimer;interval:panel.b.hideDelay||0;onTriggered:if(panel.controller.mode==="mouse" && !hover.hovered && !badge.hovered)panel.controller.close()}
    HoverHandler {id:hover;onHoveredChanged:if(hovered)hideTimer.stop();else if(panel.controller.mode==="mouse")hideTimer.restart()}
    Connections {target:badge;function onHoveredChanged(){if(badge.hovered)hideTimer.stop();else if(panel.controller.mode==="mouse")hideTimer.restart();}}
    Rectangle {
        anchors.fill:parent
        color:panel.a.carouselBackground===false?"transparent":Qt.rgba(panel.controller.background.r,panel.controller.background.g,panel.controller.background.b,panel.controller.surfaceOpacity)
        radius:panel.controller.surfaceRadius;border.color:panel.controller.surfaceBorderColor;border.width:panel.a.carouselBackground===false?0:panel.controller.surfaceBorderWidth
    }
    LauncherKeyScope {
        anchors.fill:parent;focus:panel.visible && panel.controller.mode==="keyboard"
        onFocusChanged:if(focus)forceActiveFocus()
        onMoveRequested:(dx,dy)=>carousel.move(dx,dy)
        onLaunchRequested:forceNew=>panel.controller.launch(panel.controller.selected,forceNew)
        onPageRequested:delta=>panel.controller.nextPage(delta)
        onCloseRequested:panel.controller.close()
        Loader {
            anchors.fill:parent;anchors.margins:8;anchors.bottomMargin:56
            active:panel.visible
            sourceComponent:CarouselView {id:carouselView;controller:panel.controller;circular:true}
            id:carouselLoader
        }
    }
    // Keep delegates unloaded while hidden; forward only while the view exists.
    QtObject {id:carousel;function move(dx,dy){if(carouselLoader.item)(carouselLoader.item as CarouselView).move(dx,dy);}}
    PageSwitcher {controller:panel.controller;x:8;y:parent.height-52;width:parent.width-16;height:24}
    ErrorIndicator {id:badge;controller:panel.controller;side:panel.position==="center"?"right":panel.position;active:panel.visible;x:8;y:parent.height-24;width:parent.width-16;height:20}
}
