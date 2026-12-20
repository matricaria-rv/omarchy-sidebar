pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Window
import Quickshell
import QtTest
import "../qml"
import "../qml/Appearance.js" as Appearance

ShellRoot {
    id:probe
    property int stage:0
    property string kept:""
    property var editor:null
    QtObject {
        id:control
        property var config:({version:1,appearance:{columns:3,rows:4,iconSize:48,spacing:12,side:"right",opacity:0.95,radius:0,autoTheme:true,background:"#202830",foreground:"#eeeeee",accent:"#dd8844",displayMode:"linear",carouselUnit:"row",carouselRadius:220,carouselIconSize:48,carouselSpacing:16,carouselDuration:30,carouselLoop:false,circularRows:1,autoSeparators:true},behavior:{toggleKey:"SUPER + ALT + Z",settingsKey:"SUPER + ALT + F10",edgeWidth:2,edgeStart:0,edgeEnd:100,openDelay:150,hideDelay:300,animationDuration:180,autostart:true,blockFullscreen:true},pages:[{id:"main",name:"Test",items:[{kind:"folder",name:"A",path:"/tmp",row:0,column:0,customIcon:Quickshell.env("SIDEBAR_SMOKE_SVG")},{kind:"folder",name:"B",customIcon:Quickshell.env("SIDEBAR_SMOKE_PNG"),path:"/tmp",row:0,column:2},{kind:"folder",name:"C",customIcon:Quickshell.env("SIDEBAR_SMOKE_SVG"),path:"/tmp",row:2,column:1},{kind:"folder",name:"D",customIcon:Quickshell.env("SIDEBAR_SMOKE_SVG"),path:"/tmp",row:3,column:0}],separators:[{kind:"separator",id:"line",position:2,autoColor:true}]}]})
        property color background:"#202830"
        property color foreground:"#eeeeee"
        property color accent:"#dd8844"
        property string saveStatus:""
        property string error:""
        function close(){}
        function save(value){}
        function request(action,value){return true;}
    }
    Settings {id:settingsWindow;controller:control}
    QtObject {
        id:runtime
        readonly property var appearance:settingsWindow.revision>=0 && settingsWindow.draft?Appearance.effective(settingsWindow.draft.appearance):({})
        readonly property var items:settingsWindow.draftPage?settingsWindow.draftPage.items:[]
        readonly property var separators:settingsWindow.separators
        readonly property color background:control.background
        readonly property color foreground:control.foreground
        readonly property color accent:control.accent
        property string iconRoot:""
        property int selected:0
        function isRunning(entry){return false;}
        function launch(index,forceNew){}
        function nextPage(delta){}
        function close(){}
    }
    FloatingWindow {
        id:host;visible:true;implicitWidth:720;implicitHeight:640;color:"transparent"
        CarouselView {id:view;anchors.fill:parent;controller:runtime;circular:runtime.appearance.displayMode==="circular";sideways:runtime.appearance.side==="top"}
    }
    TestCase {id:driver;when:false}
    function find(item,name){if(item.objectName===name)return item;for(const child of(item.children||[])){const r=find(child,name);if(r)return r;}return null;}
    function check(value,message){if(!value){console.error(message);Qt.exit(1);throw new Error(message);}}
    function update(key,value){Appearance.set(settingsWindow.draft.appearance,key,value);settingsWindow.revision++;}
    function wheelField(name){
        const field=find(settingsWindow.contentItem,name),scroll=find(settingsWindow.contentItem,"appearanceScroll").contentItem as Flickable;
        const point=field.mapToItem(scroll.contentItem,0,0);scroll.contentY=Math.max(0,point.y-60);driver.wait(15);
        driver.mouseWheel(field,field.width/2,field.height/2,0,120,Qt.NoButton,Qt.NoModifier,1);
    }
    function chooseMode(index){const selector=find(settingsWindow.contentItem,"displayModeSelector");selector.currentIndex=index;selector.activated(index);}
    Timer {
        running:true;repeat:true;interval:200
        onTriggered:{
            stop();
            if(probe.stage===0){
                settingsWindow.showSettings();probe.kept=JSON.stringify(settingsWindow.draft.pages);probe.find(settingsWindow.contentItem,"mainTabs").currentIndex=3;driver.wait(30);
                probe.check(probe.find(settingsWindow.contentItem,"mainTabs").count===7,"appearance menu did not merge");
                probe.editor=probe.find(settingsWindow.contentItem,"globalDecorationEditor");probe.editor.openEditor();driver.wait(20);
                for(let index=0;index<4;index++){
                    const scroll=probe.editor.formScroll.contentItem as Flickable;scroll.contentY=0;driver.wait(10);
                    const tab=probe.editor.stateTabs.itemAt(index);driver.mouseClick(tab,tab.width/2,tab.height/2,Qt.LeftButton,Qt.NoModifier,1);
                    const field=probe.editor.imageField;field.forceActiveFocus();driver.keyClick(Qt.Key_A,Qt.ControlModifier,1);
                    for(const c of Quickshell.env("SIDEBAR_SMOKE_SVG"))driver.keyClick(c,Qt.NoModifier,1);
                    probe.editor.update("scale",1+index/10);
                    const tint=probe.editor.tintSwitch;const point=tint.mapToItem(scroll.contentItem,0,0);scroll.contentY=Math.max(0,point.y-40);driver.wait(10);
                    driver.mouseClick(tint,20,tint.height/2,Qt.LeftButton,Qt.NoModifier,1);
                    const state=["hovered","selected","running","center"][index];
                    probe.check(settingsWindow.draft.appearance.decorations[state].image===Quickshell.env("SIDEBAR_SMOKE_SVG") && settingsWindow.draft.appearance.decorations[state].colorMode==="accent","state tab/tint not connected: "+state);
                }
                probe.editor.closeDialogs();driver.wait(15);
                probe.wheelField("shared-iconSize");probe.check(runtime.appearance.carouselIconSize===49,"shared icon size did not update effective style");
                probe.check(!probe.find(settingsWindow.contentItem,"circularRows").visible,"circular fields leaked into linear mode");
                probe.chooseMode(2);driver.wait(15);probe.wheelField("circularRows");probe.check(runtime.appearance.circularRows===2,"ring count field not connected");
                probe.wheelField("heroOffsetX");probe.check(runtime.appearance.heroOffsetX===1,"hero offset field not connected");
                probe.check(!probe.find(settingsWindow.contentItem,"carouselUnit").visible,"linear row option leaked into circular mode");
                probe.chooseMode(1);probe.check(runtime.appearance.carouselIconSize===49,"switch lost specific linear setting");
                (probe.find(settingsWindow.contentItem,"appearanceScroll").contentItem as Flickable).contentY=0;driver.wait(15);
                const profiles=probe.find(settingsWindow.contentItem,"stylePresetEditor"),name=probe.find(profiles,"presetName");name.text="First";profiles.perform("create");
                probe.check(settingsWindow.draft.stylePresets.length===1,"preset UI create failed");name.text="Renamed";profiles.perform("rename");probe.check(settingsWindow.draft.stylePresets[0].name==="Renamed","preset UI rename failed");
                probe.update("iconSize",64);profiles.perform("save");probe.update("iconSize",32);profiles.perform("load");probe.check(runtime.appearance.carouselIconSize===64,"preset load not connected to runtime appearance");
                profiles.perform("remove");probe.check(settingsWindow.draft.stylePresets.length===0,"preset UI delete failed");
                settingsWindow.visible=false;view.Window.window.requestActivate();view.forceActiveFocus();driver.wait(20);runtime.selected=0;
                driver.keyClick(Qt.Key_D,Qt.NoModifier,1);probe.check(runtime.selected===1,"row D did not move within row");
                driver.keyClick(Qt.Key_S,Qt.NoModifier,1);probe.check(runtime.selected===2,"row S did not move to next occupied row");
                driver.keyClick(Qt.Key_W,Qt.NoModifier,1);probe.check(runtime.selected===0 || runtime.selected===1,"row W failed");
                driver.mouseWheel(view,30,30,0,-120,Qt.NoButton,Qt.NoModifier,1);probe.check(runtime.selected===2,"row wheel moved icon rather than row");
                probe.chooseMode(2);probe.update("circularRows",3);probe.update("carouselRadius",260);probe.update("iconSize",48);probe.update("arcBoundarySeparators",true);
            }else if(probe.stage===1){
                probe.check(view.blockMode && view.slots.every(s=>s.kind==="block"),"concentric mode not connected");
                const before=JSON.stringify(view.boundaryAngles);view.forceActiveFocus();runtime.selected=0;driver.keyClick(Qt.Key_S,Qt.NoModifier,1);probe.check(runtime.selected===2,"block S did not preserve local rows");
                driver.mouseWheel(view,20,20,0,-120,Qt.NoButton,Qt.NoModifier,1);probe.check(runtime.selected===3,"wheel did not advance rectangular block");
                probe.check(JSON.stringify(view.boundaryAngles)===before,"stationary boundaries rotated");
                probe.update("circularPosition","right");
            }else if(probe.stage===2){
                probe.check(view.slots[0].separators.some(s=>s.id==="line"),"internal separator left rectangular block");
                probe.check(view.orbit.x===view.width,"side circle center is not at edge");const x=view.orbit.x,hero=view.heroCenter.x;
                probe.update("heroOffsetX",(runtime.appearance.heroOffsetX||0)-25);probe.check(view.orbit.x===x && view.heroCenter.x===hero-25,"hero offset changed circle center");
                probe.chooseMode(1);probe.check(runtime.appearance.iconSize===48,"shared icon size not kept across modes");probe.chooseMode(2);probe.update("circularPosition","center");
            }else{
                probe.check(JSON.stringify(settingsWindow.draft.pages)===probe.kept,"styles or carousel edited pinned programs");
                view.grabToImage(result=>{probe.check(result.saveToFile("/tmp/sidebar-appearance-preview.png"),"snapshot failed");console.log("APPEARANCE_SMOKE_OK");Qt.quit();});stop();
            }
            probe.stage++;if(probe.stage<=3)start();
        }
    }
}
