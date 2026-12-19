import QtQuick

MouseArea {
    hoverEnabled:true
    signal launchRequested(bool forceNew)
    // Release events can lose modifiers when Shift is released before the button.
    property bool shiftAtPress:false
    onPressed:mouse=>shiftAtPress=!!(mouse.modifiers & Qt.ShiftModifier)
    onCanceled:shiftAtPress=false
    onClicked:mouse=>{
        const forceNew=shiftAtPress || !!(mouse.modifiers & Qt.ShiftModifier);
        console.debug("launch input=mouse forceNew="+forceNew+" shiftAtPress="+shiftAtPress+" clickModifiers="+mouse.modifiers);
        shiftAtPress=false;
        launchRequested(forceNew);
    }
}
