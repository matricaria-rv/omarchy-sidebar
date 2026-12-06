import QtQuick

MouseArea {
    hoverEnabled:true
    signal launchRequested(bool forceNew)
    onClicked:mouse=>launchRequested(!!(mouse.modifiers & Qt.ShiftModifier))
}
