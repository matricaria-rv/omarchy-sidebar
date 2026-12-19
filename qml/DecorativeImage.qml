import QtQuick
import QtQuick.Window
import Quickshell
import "Decoration.js" as Decoration

Item {
    id:decoration
    required property var config
    required property color themeAccent
    property string iconRoot:""
    property bool animationsEnabled:true
    readonly property string imageSource:Decoration.source(config.image||"",iconRoot,Quickshell.env("HOME"))
    readonly property real density:Screen.devicePixelRatio||1
    property bool ready:false
    property alias canvas:picture
    property real spinAngle:0
    rotation:Decoration.value(config,"rotation",0)+spinAngle
    opacity:Decoration.value(config,"opacity",1)
    NumberAnimation on spinAngle {
        running:decoration.visible && decoration.ready && decoration.animationsEnabled && !!decoration.config.spin && (decoration.config.spinSpeed===undefined?30:decoration.config.spinSpeed)!==0
        from:0;to:(decoration.config.spinSpeed===undefined?30:decoration.config.spinSpeed)>0?360:-360
        duration:Math.min(2147483647,360000/(Math.abs(decoration.config.spinSpeed===undefined?30:decoration.config.spinSpeed)||1))
        loops:Animation.Infinite
    }
    Canvas {
        id:picture;anchors.fill:parent
        property string previousSource:""
        property bool complete:false
        function reload(){
            if(!complete)return;
            decoration.ready=false;
            if(previousSource)unloadImage(previousSource);
            previousSource=decoration.imageSource;
            if(previousSource)loadImage(previousSource,Qt.size(Math.max(1,Math.ceil(width*decoration.density)),Math.max(1,Math.ceil(height*decoration.density))));
            decoration.ready=!!previousSource && isImageLoaded(previousSource);
            requestPaint();
        }
        Component.onCompleted:{complete=true;reload();}
        Connections {target:decoration;function onImageSourceChanged(){picture.reload();}function onDensityChanged(){picture.reload();}function onThemeAccentChanged(){picture.requestPaint();}function onConfigChanged(){picture.requestPaint();}}
        onImageLoaded:{decoration.ready=isImageLoaded(decoration.imageSource);requestPaint();}
        onWidthChanged:if(complete)Qt.callLater(picture.reload)
        onHeightChanged:if(complete)Qt.callLater(picture.reload)
        onPaint:{
            const ctx=getContext("2d");ctx.reset();ctx.clearRect(0,0,width,height);
            if(!decoration.ready)return;
            ctx.drawImage(decoration.imageSource,0,0,width,height);
            if(decoration.config.colorMode==="accent"){
                ctx.globalCompositeOperation="source-in";ctx.fillStyle=decoration.themeAccent;ctx.fillRect(0,0,width,height);
            }
        }
    }
}
