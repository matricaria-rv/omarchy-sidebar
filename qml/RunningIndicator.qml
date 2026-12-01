import QtQuick
Item {
    id: highlight
    required property real iconSize
    required property var appearance
    required property color themeAccent
    property bool running: false
    property bool hovered: false
    property bool selected: false
    readonly property color color: appearance.runningAutoColor!==false ? themeAccent : (appearance.runningColor||themeAccent)
    readonly property real fillStrength: selected ? 0.56 : hovered ? 0.36 : running ? 0.22*(appearance.runningOpacity===undefined?1:appearance.runningOpacity) : 0
    width:iconSize;height:iconSize
    Rectangle {
        anchors.fill:parent;radius:8
        color:highlight.selected || highlight.hovered ? highlight.themeAccent : highlight.color
        opacity:highlight.fillStrength
        Behavior on opacity {NumberAnimation{duration:120}}
    }
    Rectangle {
        anchors.fill:parent;radius:8;color:"transparent"
        border.color:highlight.themeAccent;border.width:highlight.selected?2:highlight.hovered?1:0
    }
}
