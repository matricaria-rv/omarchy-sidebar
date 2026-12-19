import QtQuick
import "KeyMap.js" as KeyMap

FocusScope {
    signal interacted()
    signal launchRequested(bool forceNew)
    signal moveRequested(int dx,int dy)
    signal pageRequested(int delta)
    signal closeRequested()
    Keys.onPressed:event=>{
        const direction=KeyMap.direction(event.key,event.nativeScanCode,event.text),dx=direction.x,dy=direction.y;
        if(dx||dy) moveRequested(dx,dy);
        else if(event.key===Qt.Key_Return || event.key===Qt.Key_Enter || event.key===Qt.Key_Space) launchRequested(!!(event.modifiers & Qt.ShiftModifier));
        else if(event.key===Qt.Key_PageUp) pageRequested(-1);
        else if(event.key===Qt.Key_PageDown) pageRequested(1);
        else if(event.key===Qt.Key_Escape) closeRequested();
        else {event.accepted=false;return;}
        interacted();event.accepted=true;
    }
}
