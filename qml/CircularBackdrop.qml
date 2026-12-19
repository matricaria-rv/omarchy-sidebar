import QtQuick

Canvas {
    id:backdrop
    required property var orbit
    required property real outerRadius
    required property real innerRadius
    required property color fillColor
    required property color borderColor
    property real borderWidth:1
    property bool ring:false
    onOrbitChanged:requestPaint()
    onOuterRadiusChanged:requestPaint()
    onInnerRadiusChanged:requestPaint()
    onFillColorChanged:requestPaint()
    onBorderColorChanged:requestPaint()
    onBorderWidthChanged:requestPaint()
    onRingChanged:requestPaint()
    onWidthChanged:requestPaint()
    onHeightChanged:requestPaint()
    onPaint:{
        const ctx=getContext("2d"),outer=Math.max(0,outerRadius-borderWidth/2),inner=Math.min(outer,innerRadius);
        ctx.reset();ctx.clearRect(0,0,width,height);
        if(ring){
            ctx.beginPath();ctx.arc(orbit.x,orbit.y,(outer+inner)/2,0,Math.PI*2);
            ctx.strokeStyle=fillColor;ctx.lineWidth=outer-inner;ctx.stroke();
        }else{
            ctx.beginPath();ctx.arc(orbit.x,orbit.y,outer,0,Math.PI*2);ctx.fillStyle=fillColor;ctx.fill();
        }
        if(borderWidth>0){
            ctx.strokeStyle=borderColor;ctx.lineWidth=borderWidth;
            ctx.beginPath();ctx.arc(orbit.x,orbit.y,outer,0,Math.PI*2);ctx.stroke();
            if(ring){ctx.beginPath();ctx.arc(orbit.x,orbit.y,inner,0,Math.PI*2);ctx.stroke();}
        }
    }
}
