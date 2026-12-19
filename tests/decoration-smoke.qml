pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls
import Quickshell
import QtTest
import "../qml"
import "../qml/Decoration.js" as Decoration

ShellRoot {
    id:probe
    property int stage:0
    property int moves:0
    property int clicks:0
    property int wheels:0
    property real stoppedAngle:0
    property var owner:({decorations:{hovered:{image:Quickshell.env("SIDEBAR_SMOKE_SVG"),spin:true,spinSpeed:120,colorMode:"accent",scale:1.5,opacity:0.8,offsetX:5,rotation:10}}})
    property var appEntry:({kind:"folder",icon:"folder",customIcon:Quickshell.env("SIDEBAR_SMOKE_PNG"),row:2,column:1})
    property var appStyle:({decorations:{hovered:{image:Quickshell.env("SIDEBAR_SMOKE_SVG")},selected:{image:Quickshell.env("SIDEBAR_SMOKE_PNG")},running:{image:Quickshell.env("SIDEBAR_SMOKE_SVG")},center:{image:Quickshell.env("SIDEBAR_SMOKE_PNG")}}})
    PanelSession {id:session}
    FloatingWindow {
        id:host;visible:true;implicitWidth:760;implicitHeight:660;color:"transparent"
        Item {
            id:scene;anchors.fill:parent
            CircularBackdrop {id:backdrop;x:340;y:0;width:400;height:400;orbit:({x:200,y:200});outerRadius:180;innerRadius:110;ring:true;fillColor:"#202830";borderColor:"#cccccc"}
            RadialSeparator {id:radial;x:500;y:158;width:80;height:80;entry:({displayMode:"line",length:100,thickness:3,opacity:1});angle:0;accent:"#ffaa66";foreground:"#dddddd"}
            DecorationEditor {id:editor;x:10;y:390;width:320;target:probe.appEntry;perItem:true;foreground:"#eeeeee";backgroundColor:"#202830";accent:"#ff8800";globalSettings:probe.owner.decorations;onChanged:revision++}
            RunningIndicator {id:mark;x:30;y:40;iconSize:64;entry:probe.appEntry;appearance:probe.appStyle;themeAccent:"#ff8800";hovered:true}
            AppIcon {id:appIcon;x:30;y:40;width:64;height:64;entry:probe.appEntry}
            DecorativeImage {id:wide;x:200;y:400;width:100;height:100;config:({image:Quickshell.env("SIDEBAR_SMOKE_WIDE")});themeAccent:"#ff8800"}
            DecorativeImage {id:art;x:150;y:40;width:100;height:100;config:probe.owner.decorations.hovered;themeAccent:"#ff8800"}
            LauncherKeyScope {
                id:inputScope;x:10;y:230;width:300;height:120;focus:session.opened
                onFocusChanged:if(focus)forceActiveFocus()
                onMoveRequested:(dx,dy)=>probe.moves++
                onLaunchRequested:forceNew=>probe.clicks++
                onCloseRequested:session.close()
                Rectangle {anchors.fill:parent;color:"#35404c"}
                LauncherMouseArea {id:hit;anchors.fill:parent;onLaunchRequested:forceNew=>{if(!session.opened)session.open("test-screen");else probe.clicks++;}}
                CarouselWheelHandler {onStepped:delta=>probe.wheels+=delta}
                Label {anchors.centerIn:parent;text:"Mouse + wheel + keyboard";color:"white"}
            }
        }
    }
    TestCase {id:driver;when:false}
    function check(value,message){if(!value){console.error(message);Qt.exit(1);throw new Error(message);}}
    function pixel(canvas,x,y){return canvas.getContext("2d").getImageData(x,y,1,1).data;}
    Timer {
        running:true;repeat:true;interval:160
        onTriggered:{
            if(probe.stage===0){
                probe.check(wide.ready && Math.abs(wide.fitted.height-50)<1 && Math.abs(wide.fitted.y-25)<1,"non-square decorative image lost aspect or centering");
                probe.check(probe.pixel(wide.canvas,50,0)[3]===0 && probe.pixel(wide.canvas,50,50)[3]>200,"non-square image stretched or offset");
                probe.check(art.ready && mark.customReady,"decoration did not load");
                const center=probe.pixel(art.canvas,50,50),corner=probe.pixel(art.canvas,0,0);
                probe.check(center[0]>240 && center[1]>100 && center[2]<15 && center[3]>240,"accent tint not applied");
                probe.check(corner[3]===0,"SVG transparency lost");
                probe.check(probe.pixel(backdrop,0,0)[3]===0 && probe.pixel(backdrop,200,200)[3]===0 && probe.pixel(backdrop,340,200)[3]>200,"ring background not transparent");
                driver.mouseClick(hit,20,20,Qt.LeftButton,Qt.NoModifier,1);
                driver.keyClick(Qt.Key_D,Qt.NoModifier,1);driver.mouseWheel(hit,20,20,-120,0,Qt.NoButton,Qt.NoModifier,1);
                probe.check(session.mode==="open" && probe.moves===1 && probe.wheels===1,"mouse open did not allow keys and wheel");
                session.close();session.open("test-screen");inputScope.forceActiveFocus();
                driver.mouseClick(hit,20,20,Qt.LeftButton,Qt.NoModifier,1);driver.keyClick(Qt.Key_Space,Qt.NoModifier,1);
                probe.check(probe.clicks===2 && session.mode==="open","keyboard open did not allow mouse and keys");
                driver.keyClick(Qt.Key_Escape,Qt.NoModifier,1);probe.check(!session.opened,"Escape did not close common session");
                mark.hovered=false;mark.running=true;probe.check(mark.decorationState==="running","running state lost");
                mark.selected=true;probe.check(mark.decorationState==="selected","selected state lost");mark.central=true;probe.check(mark.decorationState==="center","center state lost");
                editor.update("image",Quickshell.env("SIDEBAR_SMOKE_SVG"));editor.update("scale",2);
                probe.check(probe.appEntry.decorations.enabled && probe.appEntry.decorations.hovered.scale===2,"individual editor did not update original shortcut");
                probe.check(probe.appEntry.customIcon===Quickshell.env("SIDEBAR_SMOKE_PNG") && probe.appEntry.row===2,"decoration replaced icon or coordinates");
                backdrop.ring=false;radial.angle=90;
            }else if(probe.stage===1){
                probe.check(art.spinAngle>0,"decoration spin did not run");art.animationsEnabled=false;probe.stoppedAngle=art.spinAngle;
                probe.check(probe.pixel(backdrop,200,200)[3]>200,"disc center stayed transparent");
                const box=mark.children.find(child=>child.objectName==="decorationLoader");
                const point=box.item.mapToItem(mark,box.item.width/2,box.item.height/2);
                probe.check(Math.abs(point.x-mark.width/2)<0.01 && Math.abs(point.y-mark.height/2)<0.01,"decoration center differs from icon center");
                const selected=Decoration.resolve(probe.appStyle,probe.appEntry,"hovered");probe.check(selected.scale===2,"individual priority lost");
                editor.reset();probe.check(!probe.appEntry.decorations.hovered,"reset did not restore inheritance");
                const line=radial.children[0];probe.check(probe.pixel(line,40,10)[3]>0 && probe.pixel(line,10,40)[3]===0,"radial separator did not rotate");
            }else{
                probe.check(art.spinAngle===probe.stoppedAngle,"hidden/disabled animation kept running");
                backdrop.ring=true;
                scene.grabToImage(result=>{probe.check(result.saveToFile("/tmp/sidebar-correction-preview.png"),"snapshot failed");console.log("DECORATION_SMOKE_OK");Qt.quit();});stop();
            }
            probe.stage++;
        }
    }
}
