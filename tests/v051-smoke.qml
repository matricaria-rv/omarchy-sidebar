pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls
import Quickshell
import QtTest
import "../qml"
import "../qml/GridLayout.js" as GridLayout

ShellRoot {
    id:probe
    property int stage:0
    property int number:5
    property real alpha:0.5
    property int pageChanges:0
    property real scrolledX:0
    property var headers:[{kind:"separator",id:"header",position:1.5,displayMode:"lineText",text:"ПРОЄКТИ",fontSize:20,length:100,opacity:0.4}]
    QtObject {
        id:fakeController
        property var config:({version:1,appearance:{columns:3,rows:12,spacing:12,iconSize:48,opacity:1,radius:0,autoTheme:true,background:"#222222",foreground:"#eeeeee",accent:"#dd8844"},behavior:{toggleKey:"SUPER + ALT + Z",settingsKey:"SUPER + ALT + F10",edgeWidth:2,edgeStart:0,edgeEnd:100,openDelay:150,hideDelay:300,animationDuration:180,autostart:true,blockFullscreen:true},pages:[{id:"main",items:[]}]})
        property color foreground:"#eeeeee"
        property color background:"#222222"
        property color accent:"#dd8844"
        property string error:""
        property string saveStatus:""
        function close(){}
        function save(config){}
    }
    Settings {id:settings;controller:fakeController}
    FloatingWindow {
        id:controlsHost;visible:true;implicitWidth:420;implicitHeight:360
        ScrollView {
            id:numericScroll;width:220;height:180;contentHeight:1000;contentWidth:220
            Item {
                implicitWidth:220;implicitHeight:1000
                WheelSpinBox {id:spin;x:10;y:160;width:170;from:0;to:10;value:probe.number;onValueModified:probe.number=value}
                WheelSlider {id:slider;x:10;y:220;width:170;from:0;to:1;value:probe.alpha;onMoved:probe.alpha=value}
            }
        }
        ScrollView {
            id:horizontal;y:200;width:220;height:80;contentWidth:1000;contentHeight:80
            Flickable {
                id:horizontalViewport;contentWidth:1000;contentHeight:80;boundsBehavior:Flickable.StopAtBounds
                GridWheelHandler {scrollView:horizontal;viewport:horizontalViewport;sideways:true;step:60;onPageStep:delta=>probe.pageChanges+=delta}
                Rectangle {width:1000;height:80;color:"#444444"}
            }
        }
        ScrollView {
            id:verticalScroll;x:240;width:150;height:180;contentWidth:150;contentHeight:1000
            Flickable {
                id:verticalViewport;contentWidth:150;contentHeight:1000;boundsBehavior:Flickable.StopAtBounds
                GridWheelHandler {scrollView:verticalScroll;viewport:verticalViewport;sideways:false}
                Rectangle {width:150;height:1000;color:"#444444"}
            }
        }
        RunningIndicator {id:highlight;x:300;y:200;iconSize:48;appearance:({runningOpacity:1});themeAccent:fakeController.accent;running:true}
    }
    FloatingWindow {
        id:headerHost;visible:true;implicitWidth:200;implicitHeight:480;color:fakeController.background
        Item {
            id:picture;anchors.fill:parent
            Repeater {
                model:18
                delegate:Rectangle {
                    required property int index
                    readonly property var pos:GridLayout.pixel(Math.floor(index/3),index%3,3,false,60,12,48,probe.headers)
                    x:16+pos.x;y:16+pos.y;width:48;height:48;color:"#555555";radius:6
                    Text {anchors.centerIn:parent;text:String(parent.index+1);color:"white"}
                }
            }
            SeparatorLine {id:header;x:16+geometry.x;y:16+geometry.y;entry:probe.headers[0];layoutSeparators:probe.headers;areaWidth:168;columns:3;rows:6;pitch:60;gap:12;blockSpacing:48;themeColor:fakeController.accent}
        }
    }
    TestCase {id:driver;when:false}
    function check(value,message){if(!value){console.error(message);Qt.exit(1);throw new Error(message);}}
    function find(item,name){if(item.objectName===name)return item;for(const child of(item.children||[])){const found=find(child,name);if(found)return found;}return null;}
    Timer {
        id:clock;running:true;repeat:true;interval:160
        onTriggered:{
            if(probe.stage===0){
                const view=numericScroll.contentItem as Flickable;view.contentY=80;
                driver.mouseWheel(spin,50,10,0,120,Qt.NoButton,Qt.NoModifier,1);
                probe.check(probe.number===6 && view.contentY===80,"spin wheel changed page scroll or failed to update model");
                driver.mouseWheel(slider,50,10,0,-120,Qt.NoButton,Qt.NoModifier,1);
                probe.check(probe.alpha<0.5 && view.contentY===80,"slider wheel failed or scrolled page");
                probe.number=0;probe.alpha=0.8;
            }else if(probe.stage===1){
                probe.check(spin.value===0 && slider.value===0.8,"wheel broke source bindings");
                driver.mouseWheel(spin,50,10,0,-120,Qt.NoButton,Qt.NoModifier,1);
                probe.check((numericScroll.contentItem as Flickable).contentY===80,"clamped numeric wheel leaked to page scroll");
                driver.mouseWheel(horizontalViewport,60,20,0,-120,Qt.NoButton,Qt.NoModifier,1);
                probe.check(horizontalViewport.contentX>0 && horizontalViewport.contentY===0,"ordinary wheel did not scroll horizontally");probe.scrolledX=horizontalViewport.contentX;
                driver.mouseWheel(horizontalViewport,60,20,0,-120,Qt.NoButton,Qt.ShiftModifier,1);
                probe.check(probe.pageChanges===1 && horizontalViewport.contentX===probe.scrolledX,"Shift wheel also scrolled content");
                driver.mouseWheel(horizontalViewport,60,20,-120,0,Qt.NoButton,Qt.NoModifier,1);
                probe.check(horizontalViewport.contentX>probe.scrolledX,"horizontal-axis wheel was ignored");
                driver.mouseWheel(verticalViewport,40,40,0,-120,Qt.NoButton,Qt.NoModifier,1);probe.check(verticalViewport.contentY>0,"vertical normal wheel was blocked");
                const a=highlight.fillStrength;highlight.hovered=true;probe.check(highlight.fillStrength>a,"running and hover states identical");const b=highlight.fillStrength;highlight.selected=true;probe.check(highlight.fillStrength>b,"keyboard selection identical to hover");
                const text=probe.find(header,"separatorText");probe.check(text.visible && text.paintedWidth>0 && text.height>=20,"text header is not painted");
                const before=GridLayout.pixel(1,0,3,false,60,12,48,probe.headers),after=GridLayout.pixel(2,0,3,false,60,12,48,probe.headers);
                probe.check(header.y>=16+before.y+48 && header.y+header.height<=16+after.y,"header overlaps icons");
                settings.showSettings();
            }else if(probe.stage===2 || probe.stage===4){
                probe.check(settings.visible && settings.backingWindowVisible,"settings failed to map");
                settings.closed(); // Simulate the public compositor-close signal, then remap the real offscreen window.
            }else if(probe.stage===3 || probe.stage===5){
                probe.check(!settings.visible,"native close left proxy visible");
                probe.check(settings.showSettings().visible,"settings failed to reopen after native close");
            }else{
                settings.put(0,{kind:"command",name:"draft",command:"true"},-1);settings.minimized=true;
                const reply=settings.showSettings();probe.check(reply.reused && !settings.minimized && settings.itemAt(0).name==="draft","repeated IPC discarded draft or left minimized");
                clock.stop();
                const path=Quickshell.env("SIDEBAR_SNAPSHOT_OUTPUT");
                if(path)picture.grabToImage(result=>{probe.check(result.saveToFile(path),"snapshot failed");console.log("V051_SMOKE_OK");Qt.quit();});
                else {console.log("V051_SMOKE_OK");Qt.quit();}
            }
            probe.stage++;
        }
    }
}
