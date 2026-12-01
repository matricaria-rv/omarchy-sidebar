import QtQuick
import QtQuick.Controls

SpinBox {
    id:field
    wheelEnabled:false
    WheelHandler {
        target:null;blocking:true
        acceptedDevices:PointerDevice.Mouse|PointerDevice.TouchPad
        property real remainder:0
        onWheel:event=>{
            const delta=event.angleDelta.y || event.angleDelta.x || event.pixelDelta.y*3 || event.pixelDelta.x*3;
            remainder+=delta/120;
            const steps=remainder<0 ? Math.ceil(remainder) : Math.floor(remainder);
            remainder-=steps;
            if(steps) {
                const before=field.value;
                for(let i=0;i<Math.abs(steps);i++) {if(steps>0)field.increase();else field.decrease();}
                if(field.value!==before) field.valueModified();
            }
            event.accepted=true;
        }
    }
}
