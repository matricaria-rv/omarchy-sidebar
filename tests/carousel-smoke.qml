pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import QtTest
import "../qml"
import "../qml/CarouselLayout.js" as Carousel

ShellRoot {
    id:probe
    property int stage:0
    property string saved:""
    property int pageChanges:0
    property var launches:[]
    QtObject {
        id:fakeController
        property var appearance:({displayMode:"linear",columns:3,rows:4,side:"right",iconSize:48,spacing:12,blockSpacing:48,carouselIconSize:48,carouselRadius:180,carouselSpacing:16,carouselDuration:60,carouselLoop:false,carouselUnit:"icon",circularPosition:"center",autoSeparators:true})
        property var items:[{kind:"folder",name:"Документи",icon:"folder",customIcon:Quickshell.env("SIDEBAR_SMOKE_SVG"),path:"/tmp",row:0,column:0},{kind:"command",name:"Термінал",icon:"utilities-terminal",customIcon:Quickshell.env("SIDEBAR_SMOKE_PNG"),command:"true",row:0,column:2},{kind:"command",name:"Проєкти",icon:"folder-development",customIcon:Quickshell.env("SIDEBAR_SMOKE_JPG"),command:"true",row:3,column:1}]
        property var separators:[{kind:"separator",id:"header",position:1,displayMode:"lineText",text:"ПРОЄКТИ",fontSize:18,length:100,opacity:0.4,autoColor:true}]
        property color background:"#20252b"
        property color foreground:"#eeeeee"
        property color accent:"#dda16b"
        property string iconRoot:""
        property int selected:0
        function launch(index,forceNew){probe.launches=probe.launches.concat([{index:index,forceNew:forceNew}]);}
        function nextPage(delta){probe.pageChanges+=delta;}
        function isRunning(item){return item===items[0];}
    }
    FloatingWindow {
        id:host;visible:true;implicitWidth:700;implicitHeight:600;color:fakeController.background
        LauncherKeyScope {
            id:keys;anchors.fill:parent;focus:true
            onMoveRequested:(dx,dy)=>view.move(dx,dy)
            onLaunchRequested:forceNew=>fakeController.launch(fakeController.selected,forceNew)
            CarouselView {id:view;anchors.fill:parent;anchors.margins:12;controller:fakeController;circular:fakeController.appearance.displayMode==="circular";sideways:["top","bottom"].includes(fakeController.appearance.side)}
        }
    }
    TestCase {id:driver;when:false}
    function check(value,message){if(!value){console.error(message);Qt.exit(1);throw new Error(message);}}
    function update(key,value){const a=Object.assign({},fakeController.appearance);a[key]=value;fakeController.appearance=a;}
    Timer {
        running:true;repeat:true;interval:180
        onTriggered:{
            if(probe.stage===0){
                probe.saved=JSON.stringify({items:fakeController.items,separators:fakeController.separators});
                probe.check(view.slots.length===14,"holes or auto/user header lost");
                driver.mouseWheel(view,view.width/2,view.height/2,0,-120,Qt.NoButton,Qt.NoModifier,1);
                probe.check(fakeController.selected===1,"vertical wheel did not advance selection");
            }else if(probe.stage===1){
                probe.check(Math.abs(view.cursor-view.selectedSlot)<0.01,"linear selection did not center");
                driver.mouseWheel(view,view.width/2,view.height/2,-120,0,Qt.NoButton,Qt.NoModifier,1);
                probe.check(fakeController.selected===2,"horizontal wheel did not advance");
                view.step(1);probe.check(fakeController.selected===2,"finite end wrapped");probe.update("carouselLoop",true);view.step(1);probe.check(fakeController.selected===0,"loop did not wrap");
                const previous=fakeController.selected;
                driver.mouseWheel(view,view.width/2,view.height/2,0,-120,Qt.NoButton,Qt.ShiftModifier,1);
                probe.check(probe.pageChanges===1 && fakeController.selected===previous,"Shift wheel selected instead of page switch");
                probe.update("carouselUnit","row");
            }else if(probe.stage===2){
                probe.check(view.slots.filter(s=>s.kind==="row").length===4,"row carousel lost rows");
                fakeController.selected=1;probe.check(view.selectedSlot===0,"row did not share center");
                probe.update("side","top");keys.forceActiveFocus();driver.keyClick(Qt.Key_D,Qt.NoModifier,1);probe.check(fakeController.selected===2,"D navigation failed");
                driver.keyClick(Qt.Key_Space,Qt.ShiftModifier,1);probe.check(probe.launches.length===1 && probe.launches[0].forceNew,"Shift Space failed");
                probe.update("displayMode","circular");
            }else if(probe.stage>=3 && probe.stage<=7){
                const position=["center","left","right","top","bottom"][probe.stage-3];probe.update("circularPosition",position);
                probe.check(view.arc.sweep===(position==="center"?300:180),"wrong arc");
                probe.check(view.orbit.radius>0 && view.orbit.x>=0 && view.orbit.x<=view.width && view.orbit.y>=0 && view.orbit.y<=view.height,"orbit outside viewport");
                view.step(1);probe.check(view.selectedEntry!==null,"circular selection lost");
            }else if(probe.stage===8){
                probe.update("carouselRadius",80);probe.update("carouselIconSize",128);
                probe.check(view.orbit.radius>=view.heroSize/2+view.iconSize/2,"large icon overlaps center at minimum radius");
                probe.update("carouselRadius",180);probe.update("carouselIconSize",48);
                probe.update("circularPosition","center");fakeController.accent="#88ccaa";
                probe.check(JSON.stringify({items:fakeController.items,separators:fakeController.separators})===probe.saved,"presentation mutated canonical data");
                view.pick(1,true);probe.check(probe.launches[1].forceNew && probe.launches[1].index===1,"Shift click route lost payload");
                view.pick(0,false);probe.check(probe.launches.length===2,"unselected click launched rather than centered");
                view.pick(0,false);probe.check(probe.launches.length===3,"selected click did not launch");
            }else{
                const slots=Carousel.slots([],fakeController.separators,3,4,"icon");probe.check(Carousel.step(slots,0,1,true)===-1,"empty carousel selection invalid");
                view.grabToImage(result=>{probe.check(result.saveToFile("/tmp/sidebar-carousel-preview.png"),"snapshot failed");console.log("CAROUSEL_SMOKE_OK");Qt.quit();});
                stop();
            }
            probe.stage++;
        }
    }
}
