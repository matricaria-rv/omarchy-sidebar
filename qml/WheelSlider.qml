import QtQuick
import QtQuick.Controls

Slider {
    id:field
    stepSize:0.01
    WheelHandler {
        target:null;blocking:true
        acceptedDevices:PointerDevice.Mouse|PointerDevice.TouchPad
        onWheel:event=>{
            const delta=event.angleDelta.y||event.angleDelta.x||event.pixelDelta.y*3||event.pixelDelta.x*3;
            for(let i=0;i<Math.max(1,Math.floor(Math.abs(delta)/120));i++){if(delta>0)field.increase();else field.decrease();}
            field.moved();event.accepted=true;
        }
    }
}
