import QtQuick
import "WheelInput.js" as WheelInput

WheelHandler {
    id: handler
    target:null;blocking:true
    acceptedDevices:PointerDevice.Mouse|PointerDevice.TouchPad
    property real accumulated:0
    signal stepped(int delta)
    signal pageStep(int delta)
    function handle(event,horizontal) {
        const input=WheelInput.delta(event);
        if(input.horizontal!==horizontal || !input.value){event.accepted=false;return;}
        accumulated+=input.value*(input.pixels?1/40:1);
        if(Math.abs(accumulated)>=1) {
            const steps=Math.trunc(accumulated);accumulated-=steps;
            if(event.modifiers & Qt.ShiftModifier) pageStep(-steps); else stepped(-steps);
        }
        event.accepted=true;
    }
    onWheel:event=>handle(event,false)
    property WheelHandler horizontalHandler:WheelHandler {
        parent:handler.parent;target:null;blocking:true;orientation:Qt.Horizontal
        acceptedDevices:PointerDevice.Mouse|PointerDevice.TouchPad
        onWheel:event=>handler.handle(event,true)
    }
}
