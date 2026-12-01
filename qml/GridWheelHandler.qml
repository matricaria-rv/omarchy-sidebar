import QtQuick

WheelHandler {
    id:handler
    required property var scrollView
    property var viewport:scrollView.contentItem
    property bool sideways:false
    property real step:60
    signal pageStep(int delta)
    target:null;blocking:true
    acceptedDevices:PointerDevice.Mouse|PointerDevice.TouchPad
    function handle(event) {
        const delta=event.pixelDelta.x||event.pixelDelta.y||(event.angleDelta.x||event.angleDelta.y)/120*step;
        if(!delta){event.accepted=false;return;}
        if(event.modifiers & Qt.ShiftModifier){pageStep(delta>0?-1:1);event.accepted=true;return;}
        const view=viewport as Flickable;
        if(!view){event.accepted=false;return;}
        view.cancelFlick();
        const horizontal=sideways || Math.abs(event.pixelDelta.x||event.angleDelta.x)>Math.abs(event.pixelDelta.y||event.angleDelta.y);
        if(horizontal) view.contentX=Math.max(0,Math.min(Math.max(0,view.contentWidth-view.width),view.contentX-delta));
        else view.contentY=Math.max(0,Math.min(Math.max(0,view.contentHeight-view.height),view.contentY-delta));
        event.accepted=true;
    }
    onWheel:event=>handle(event)
    property WheelHandler horizontalHandler:WheelHandler {
        parent:handler.parent;target:null;blocking:true;orientation:Qt.Horizontal
        acceptedDevices:PointerDevice.Mouse|PointerDevice.TouchPad
        onWheel:event=>handler.handle(event)
    }
}
