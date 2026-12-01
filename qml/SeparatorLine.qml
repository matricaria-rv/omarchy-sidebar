pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls
import "GridLayout.js" as GridLayout

Item {
    id: decoration
    required property var entry
    required property real areaWidth
    property real pitch: 60
    property real gap: 12
    property real blockSpacing: gap
    required property color themeColor
    property color foregroundColor: themeColor
    property int revision: 0
    property int columns: 3
    property int rows: 12
    property bool sideways: false
    property bool allowHover: true
    property var layoutSeparators: [entry]
    property bool standalonePreview:false
    function value(key, fallback) { return revision >= 0 && entry[key] !== undefined ? entry[key] : fallback; }
    readonly property string displayMode: value("displayMode","line")
    readonly property bool withText: displayMode!=="line" && value("text","")!==""
    readonly property var geometry: revision>=0 ? standalonePreview ? ({x:(areaWidth-areaWidth*value("length",70)/100)/2,y:0,width:areaWidth*value("length",70)/100,height:Math.max(24,value("fontSize",14)+8),vertical:false}) : GridLayout.separatorFrame(entry,columns,rows,sideways,pitch,gap,areaWidth,blockSpacing,layoutSeparators) : ({})
    readonly property color color: value("autoColor", !value("color", "")) ? themeColor : (value("color", "") || themeColor)
    readonly property real lineOpacity: value("opacity",0.4)
    readonly property real textGap: value("textGap",6)
    readonly property real thickness: Math.min(value("thickness",1),geometry.vertical ? width : height)
    width: geometry.width; height: geometry.height; x: geometry.x; y: geometry.y
    opacity: displayMode==="line" ? lineOpacity : 1
    clip: true
    Text {
        id: label
        objectName:"separatorText"
        text: decoration.withText ? decoration.value("text","") : ""
        textFormat: Text.PlainText
        visible: decoration.withText && width>0 && height>=8
        font.pixelSize: decoration.value("fontSize",14)
        font.bold: decoration.value("bold",true)
        width: Math.min(implicitWidth,decoration.width)
        height: Math.min(font.pixelSize*1.5,decoration.height)
        elide: Text.ElideRight; maximumLineCount: 1
        color: decoration.value("textColorRole","accent")==="foreground" ? decoration.foregroundColor : decoration.value("textColorRole","accent")==="custom" ? decoration.value("textColor",decoration.themeColor) : decoration.themeColor
        opacity: decoration.value("textOpacity",1)
        x: decoration.geometry.vertical ? (decoration.width-width)/2 : decoration.value("textAlign","center")==="left" ? 0 : decoration.value("textAlign","center")==="right" ? decoration.width-width : (decoration.width-width)/2
        y: !decoration.geometry.vertical ? (decoration.height-height)/2 : decoration.value("textAlign","center")==="left" ? 0 : decoration.value("textAlign","center")==="right" ? decoration.height-height : (decoration.height-height)/2
    }
    Rectangle {
        visible: decoration.displayMode!=="text"
        color: decoration.color; opacity: decoration.displayMode==="line" ? 1 : decoration.lineOpacity
        x: decoration.geometry.vertical ? (decoration.width-width)/2 : 0
        y: decoration.geometry.vertical ? 0 : (decoration.height-height)/2
        width: decoration.geometry.vertical ? decoration.thickness : decoration.withText ? Math.max(0,label.x-decoration.textGap) : decoration.width
        height: decoration.geometry.vertical ? decoration.withText ? Math.max(0,label.y-decoration.textGap) : decoration.height : decoration.thickness
    }
    Rectangle {
        visible: decoration.displayMode==="lineText" && decoration.withText
        color: decoration.color; opacity: decoration.lineOpacity
        x: decoration.geometry.vertical ? (decoration.width-width)/2 : label.x+label.width+decoration.textGap
        y: decoration.geometry.vertical ? label.y+label.height+decoration.textGap : (decoration.height-height)/2
        width: decoration.geometry.vertical ? decoration.thickness : Math.max(0,decoration.width-x)
        height: decoration.geometry.vertical ? Math.max(0,decoration.height-y) : decoration.thickness
    }
    // Passive hover only: no click handler, grabs, focus or layout participation.
    HoverHandler { id: hover; margin:4; enabled:decoration.allowHover && decoration.withText }
    ToolTip.visible: hover.hovered && decoration.withText && (label.truncated || !label.visible)
    ToolTip.text: value("text","")
}
