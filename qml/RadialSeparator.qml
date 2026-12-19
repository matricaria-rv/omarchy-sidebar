import QtQuick
import QtQuick.Controls

Item {
    id:separator
    required property var entry
    required property real angle
    required property color accent
    required property color foreground
    property real labelLimit:width
    readonly property string displayMode:entry.displayMode||"line"
    readonly property bool withText:displayMode!=="line" && !!entry.text
    readonly property color lineColor:entry.autoColor===false?(entry.color||accent):accent
    readonly property real textDistance:(entry.textAlign==="left"?-1:entry.textAlign==="right"?1:0)*Math.max(0,lineLength/2-Math.max(label.width,label.height)/2)
    readonly property real lineLength:Math.min(width,height)*(entry.length===undefined?70:entry.length)/100
    Canvas {
        id:line;anchors.fill:parent
        onWidthChanged:requestPaint()
        onHeightChanged:requestPaint()
        Connections {target:separator;function onAngleChanged(){line.requestPaint();}function onEntryChanged(){line.requestPaint();}function onAccentChanged(){line.requestPaint();}}
        onPaint:{
            const ctx=getContext("2d");ctx.reset();ctx.clearRect(0,0,width,height);
            if(separator.displayMode==="text")return;
            const radians=separator.angle*Math.PI/180,offset=separator.entry.offset||0;
            ctx.translate(width/2-Math.sin(radians)*offset,height/2+Math.cos(radians)*offset);ctx.rotate(radians);
            ctx.strokeStyle=separator.lineColor;ctx.globalAlpha=separator.entry.opacity===undefined?0.4:separator.entry.opacity;
            ctx.lineWidth=separator.entry.thickness||1;
            const half=separator.lineLength/2,cut=separator.withText?Math.min(half,Math.max(label.width,label.height)/2+(separator.entry.textGap===undefined?6:separator.entry.textGap)):0;
            ctx.beginPath();ctx.moveTo(-half,0);ctx.lineTo(Math.max(-half,separator.textDistance-cut),0);ctx.moveTo(Math.min(half,separator.textDistance+cut),0);ctx.lineTo(half,0);ctx.stroke();
        }
    }
    Text {
        id:label;visible:separator.withText
        x:(parent.width-width)/2+Math.cos(separator.angle*Math.PI/180)*separator.textDistance-Math.sin(separator.angle*Math.PI/180)*(separator.entry.offset||0)
        y:(parent.height-height)/2+Math.sin(separator.angle*Math.PI/180)*separator.textDistance+Math.cos(separator.angle*Math.PI/180)*(separator.entry.offset||0)
        width:Math.min(implicitWidth,parent.width,separator.labelLimit);height:Math.min(implicitHeight,parent.height)
        text:separator.entry.text||"";textFormat:Text.PlainText;elide:Text.ElideRight
        font.pixelSize:separator.entry.fontSize||14;font.bold:separator.entry.bold!==false
        color:separator.entry.textColorRole==="foreground"?separator.foreground:separator.entry.textColorRole==="custom"?(separator.entry.textColor||separator.accent):separator.accent
        opacity:separator.entry.textOpacity===undefined?1:separator.entry.textOpacity
    }
    HoverHandler {id:hover;enabled:separator.withText}
    ToolTip.visible:hover.hovered;ToolTip.text:entry.text||""
}
