import QtQuick
Rectangle {
    required property real iconSize
    required property var appearance
    required property color themeAccent
    width: iconSize*(appearance.runningLength===undefined ? 30 : appearance.runningLength)/100
    height: appearance.runningThickness||3
    radius: height/2
    opacity: appearance.runningOpacity===undefined ? 1 : appearance.runningOpacity
    color: appearance.runningAutoColor!==false ? themeAccent : (appearance.runningColor || themeAccent)
}
