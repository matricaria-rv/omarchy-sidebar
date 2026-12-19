import QtQuick
import "WheelInput.js" as WheelInput

WheelHandler {
    id:handler
    required property var scrollView
    property var viewport:scrollView.contentItem
    property bool sideways:false
    property real step:60
    signal pageStep(int delta)
    target:null;blocking:true
    acceptedDevices:PointerDevice.Mouse|PointerDevice.TouchPad
    function handle(event,horizontalEvent) {
        const input=WheelInput.delta(event);
        if(input.horizontal!==horizontalEvent){event.accepted=false;return;}
        const delta=input.value*(input.pixels?1:step);
        if(!delta){event.accepted=false;return;}
        if(event.modifiers & Qt.ShiftModifier){pageStep(delta>0?-1:1);event.accepted=true;return;}
        const view=viewport as Flickable;
        if(!view){event.accepted=false;return;}
        view.cancelFlick();
        const horizontal=sideways || input.horizontal;
        if(horizontal) view.contentX=Math.max(0,Math.min(Math.max(0,view.contentWidth-view.width),view.contentX-delta));
        else view.contentY=Math.max(0,Math.min(Math.max(0,view.contentHeight-view.height),view.contentY-delta));
        event.accepted=true;
    }
    onWheel:event=>handle(event,false)
    property WheelHandler horizontalHandler:WheelHandler {
        parent:handler.parent;target:null;blocking:true;orientation:Qt.Horizontal
        acceptedDevices:PointerDevice.Mouse|PointerDevice.TouchPad
        onWheel:event=>handler.handle(event,true)
    }
}
