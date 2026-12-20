pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import QtTest
import "../qml"
import "../qml/Appearance.js" as Appearance

ShellRoot {
    id:probe
    property int stage:0
    property string original:""
    QtObject {
        id:control
        property var raw:({displayMode:"circular",columns:3,rows:6,iconSize:48,cellSize:64,spacing:8,blockSpacing:48,circularRows:2,circularOuterDiameter:880,circularInnerDiameter:150,circularRadialPosition:55,circularAngularOffset:0,circularPosition:"center",carouselDuration:80,carouselLoop:false,carouselRotateIcons:false})
        readonly property var appearance:Appearance.effective(raw)
        property var items:[0,1,3,5,6,8,9,11,13,15,17].map(i=>({kind:"folder",name:"Cell "+i,path:"/tmp",row:Math.floor(i/3),column:i%3,customIcon:Quickshell.env("SIDEBAR_SMOKE_SVG")}))
        property var separators:[{id:"inside",kind:"separator",position:1,length:100,autoColor:true},{id:"boundary",kind:"separator",position:2,length:100,autoColor:true},{id:"caption",kind:"separator",position:3,displayMode:"lineText",text:"ГРУПА",fontSize:16,autoColor:true}]
        property int selected:0
        property color background:"#202830"
        property color foreground:"#eeeeee"
        property color accent:"#dda16b"
        property string iconRoot:""
        function isRunning(entry){return entry===items[0];}
        function launch(index,forceNew){}
        function nextPage(delta){}
        function close(){}
    }
    FloatingWindow {
        visible:true;implicitWidth:1000;implicitHeight:960;color:"transparent"
        CarouselView {id:view;anchors.fill:parent;controller:control;circular:control.appearance.displayMode==="circular";sideways:false}
    }
    TestCase {id:driver;when:false}
    function check(value,message){if(!value){console.error(message);Qt.exit(1);throw new Error(message);}}
    function find(item,name){if(item.objectName===name)return item;for(const child of(item.children||[])){const r=find(child,name);if(r)return r;}return null;}
    function update(key,value){const raw=JSON.parse(JSON.stringify(control.raw));Appearance.set(raw,key,value);control.raw=raw;}
    function point(index){const c=find(view,"carousel-cell-"+index);check(!!c,"visible cell missing "+index);return c.mapToItem(view,c.width/2,c.height/2);}
    function distance(a,b){return Math.hypot(a.x-b.x,a.y-b.y);}
    function rotation(item){let r=0;while(item && item!==view){r+=item.rotation||0;item=item.parent;}return ((r%360)+360)%360;}
    Timer {
        running:true;repeat:true;interval:200
        onTriggered:{
            if(probe.stage===0){
                probe.original=JSON.stringify({items:control.items,separators:control.separators});
                probe.check(view.blockMode && view.slots.length===3,"rectangular blocks were not created");
                probe.check(view.slots[0].cells.length===6 && view.slots[0].cells[2].entry===null,"empty cell was compacted");
                probe.check(view.slots[0].separators.some(s=>s.id==="inside") && view.slots[1].separators.some(s=>s.id==="caption"),"internal separators left their grids");
                probe.check(view.blockBoundaries.filter(s=>s.entry.id==="boundary").length===1,"boundary duplicated or lost");
                probe.check(Math.abs(probe.distance(probe.point(0),probe.point(1))-view.blockMetrics.pitch)<0.01,"first block lost column spacing");
                probe.check(Math.abs(probe.distance(probe.point(4),probe.point(5))-2*view.blockMetrics.pitch)<0.01,"rotated block lost its rectangular geometry");
                probe.check(Math.abs(probe.distance(probe.point(4),probe.point(6))-view.blockMetrics.ypitch)<0.01,"rotated block lost row spacing");
                for(const index of [0,4]){const angle=probe.rotation(probe.find(view,"carousel-icon-"+index));probe.check(angle<0.01 || angle>359.99,"upright icon switch ignored");}
                probe.update("carouselRotateIcons",true);view.step(1);
            }else if(probe.stage===1){
                probe.check(view.selectedSlot===1,"wheel did not select next whole block");
                const angle=probe.rotation(probe.find(view,"carousel-icon-0"));probe.check(angle>1 && angle<359,"enabled icon rotation was counter-rotated");
                probe.check(Math.abs(probe.distance(probe.point(0),probe.point(1))-view.blockMetrics.pitch)<0.01,"animation deformed block");
                probe.update("carouselRotateIcons",false);probe.update("circularOuterDiameter",760);probe.update("circularInnerDiameter",180);probe.update("circularRadialPosition",25);probe.update("circularAngularOffset",20);
            }else if(probe.stage===2){
                probe.check(view.outerRadius===380 && view.innerRadius===90,"diameters not independently applied");
                probe.check(Math.abs(view.orbit.radius-162.5)<0.01 && view.angularOffset===20,"radial/angular controls disconnected");
                probe.update("iconSize",56);probe.update("cellSize",80);probe.update("spacing",12);probe.update("blockSpacing",80);
            }else if(probe.stage===3){
                probe.check(view.iconSize===56 && view.cellSize===80 && view.blockMetrics.width===264,"shared dimensions not applied to circle");
                const before=view.angleStep;probe.update("blockSpacing",0);probe.check(view.angleStep<before,"block gap not applied to angle step");
                probe.update("displayMode","linear");probe.update("carouselUnit","row");
            }else if(probe.stage===4){
                probe.check(view.iconSize===56 && view.cellSize===80 && view.gap===12,"linear dimensions differ from circle");
                probe.update("displayMode","circular");probe.update("circularOuterDiameter",880);probe.update("circularInnerDiameter",150);probe.update("circularRadialPosition",55);probe.update("circularAngularOffset",0);probe.update("blockSpacing",48);control.selected=0;
            }else{
                probe.check(JSON.stringify({items:control.items,separators:control.separators})===probe.original,"presentation changed coordinates or separators");
                view.grabToImage(result=>{probe.check(result.saveToFile("/tmp/sidebar-blocks-preview.png"),"snapshot failed");console.log("BLOCKS_SMOKE_OK");Qt.quit();});stop();
            }
            probe.stage++;
        }
    }
}
