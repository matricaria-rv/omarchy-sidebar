import QtQuick

FocusScope {
    signal interacted()
    signal launchRequested(bool forceNew)
    signal moveRequested(int dx,int dy)
    signal pageRequested(int delta)
    signal closeRequested()
    Keys.onPressed:event=>{
        const dx=(event.key===Qt.Key_Left || event.key===Qt.Key_A)?-1:(event.key===Qt.Key_Right || event.key===Qt.Key_D)?1:0;
        const dy=(event.key===Qt.Key_Up || event.key===Qt.Key_W)?-1:(event.key===Qt.Key_Down || event.key===Qt.Key_S)?1:0;
        if(dx||dy) moveRequested(dx,dy);
        else if(event.key===Qt.Key_Return || event.key===Qt.Key_Enter || event.key===Qt.Key_Space) launchRequested(!!(event.modifiers & Qt.ShiftModifier));
        else if(event.key===Qt.Key_PageUp) pageRequested(-1);
        else if(event.key===Qt.Key_PageDown) pageRequested(1);
        else if(event.key===Qt.Key_Escape) closeRequested();
        else {event.accepted=false;return;}
        interacted();event.accepted=true;
    }
}
