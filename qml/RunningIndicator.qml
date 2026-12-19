pragma ComponentBehavior: Bound
import QtQuick
import "Decoration.js" as Decoration
Item {
    id: highlight
    required property real iconSize
    required property var appearance
    required property color themeAccent
    property var entry:null
    property string iconRoot:""
    property bool central:false
    property bool animationsEnabled:true
    readonly property string decorationState:Decoration.selectedState(running,hovered,selected,central)
    readonly property var decorationConfig:Decoration.resolve(appearance,entry,decorationState) || (central?Decoration.resolve(appearance,entry,"selected"):null)
    readonly property bool customReady:!!custom.item && (custom.item as DecorativeImage).ready
    property bool running: false
    property bool hovered: false
    property bool selected: false
    readonly property color color: appearance.runningAutoColor!==false ? themeAccent : (appearance.runningColor||themeAccent)
    readonly property real fillStrength: selected ? 0.56 : hovered ? 0.36 : running ? 0.22*(appearance.runningOpacity===undefined?1:appearance.runningOpacity) : 0
    width:iconSize;height:iconSize
    Loader {
        id:custom;objectName:"decorationLoader"
        active:!!highlight.decorationConfig && !!highlight.decorationConfig.image && highlight.decorationState!==""
        width:highlight.iconSize*Decoration.value(highlight.decorationConfig,"scale",1)
        height:width
        x:(parent.width-width)/2+Decoration.value(highlight.decorationConfig,"offsetX",0)
        y:(parent.height-height)/2+Decoration.value(highlight.decorationConfig,"offsetY",0)
        sourceComponent:DecorativeImage {config:highlight.decorationConfig;themeAccent:highlight.themeAccent;iconRoot:highlight.iconRoot;animationsEnabled:highlight.animationsEnabled}
    }
    Rectangle {
        visible:!highlight.customReady
        anchors.fill:parent;radius:8
        color:highlight.selected || highlight.hovered ? highlight.themeAccent : highlight.color
        opacity:highlight.fillStrength
        Behavior on opacity {NumberAnimation{duration:120}}
    }
    Rectangle {
        visible:!highlight.customReady
        anchors.fill:parent;radius:8;color:"transparent"
        border.color:highlight.themeAccent;border.width:highlight.selected?2:highlight.hovered?1:0
    }
}
