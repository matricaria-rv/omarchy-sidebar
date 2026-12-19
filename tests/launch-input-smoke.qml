pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import QtTest
import "../qml"
import "../qml/WindowMatch.js" as WindowMatch

ShellRoot {
    id:probe
    property int stage:0
    property int focused:0
    property var requests:[]
    property var flags:[]
    property int navigation:0
    property int pages:0
    property int closed:0
    property string mode:"focus-shift"
    property var shortcut:({kind:"desktop",desktopId:"google-chrome.desktop",name:"Chrome",row:5,column:2,icon:"google-chrome",repeatCommand:"google-chrome-stable --new-window"})
    property var catalog:[{id:"google-chrome.desktop",startupClass:"Google-chrome"}]
    property var windows:[{address:"0xab12",class:"Google-chrome",mapped:true}]
    function running(){return WindowMatch.matches(shortcut,catalog,windows).length;}
    function launch(forceNew){
        flags=flags.concat([forceNew]);
        if(WindowMatch.shouldFocus(mode,forceNew) && running()) focused++;
        else requests=requests.concat([WindowMatch.launchItem(shortcut,forceNew)]);
    }
    function check(value,message){if(!value){console.error(message);Qt.exit(1);throw new Error(message);}}
    function find(item,name){if(item.objectName===name)return item;for(const child of(item.children||[])){const found=find(child,name);if(found)return found;}return null;}
    FloatingWindow {
        id:host;visible:true;implicitWidth:520;implicitHeight:600
        LauncherKeyScope {
            id:inputScope;anchors.fill:parent;focus:true
            onLaunchRequested:forceNew=>probe.launch(forceNew)
            onMoveRequested:(dx,dy)=>probe.navigation++
            onPageRequested:delta=>probe.pages+=delta
            onCloseRequested:probe.closed++
            Rectangle {
                width:80;height:80;color:"#555555"
                LauncherMouseArea {id:hit;anchors.fill:parent;onLaunchRequested:forceNew=>probe.launch(forceNew)}
            }
        }
        ItemEditor {id:editor;y:100;width:500;entry:probe.shortcut;foreground:"#eeeeee";accent:"#dd8844"}
    }
    TestCase {id:driver;when:false}
    Timer {
        running:true;repeat:true;interval:150
        onTriggered:{
            if(probe.stage===0){
                inputScope.forceActiveFocus();
                driver.mouseClick(hit,30,30,Qt.LeftButton,Qt.NoModifier,1);
                probe.check(probe.focused===1 && probe.requests.length===0 && probe.flags[0]===false,"ordinary click did not focus existing window");
                driver.mouseClick(hit,30,30,Qt.LeftButton,Qt.ShiftModifier,1);
                probe.check(probe.focused===1 && probe.requests.length===1 && probe.flags[1]===true,"Shift click did not bypass focus");
                inputScope.forceActiveFocus();driver.keyClick(Qt.Key_Return,Qt.ShiftModifier,1);driver.keyClick(Qt.Key_Enter,Qt.ShiftModifier,1);
                probe.check(probe.requests.length===3 && probe.requests.every(p=>p.kind==="command" && p.command==="google-chrome-stable --new-window"),"Shift Enter did not use repeat command");
                driver.keyClick(Qt.Key_Return,Qt.NoModifier,1);probe.check(probe.focused===2,"plain Enter did not focus");
                probe.mode="focus";driver.keyClick(Qt.Key_Return,Qt.ShiftModifier,1);probe.check(probe.requests.length===4 && probe.focused===2,"legacy focus mode consumed Shift");
            }else if(probe.stage===1){
                const field=probe.find(editor,"repeatCommandField");field.forceActiveFocus();driver.keyClick(Qt.Key_A,Qt.ControlModifier,1);driver.keyClick(Qt.Key_Backspace,Qt.NoModifier,1);
                probe.check(probe.shortcut.repeatCommand==="","repeat command editor did not clear original item");
                inputScope.forceActiveFocus();driver.keyClick(Qt.Key_Return,Qt.ShiftModifier,1);
                probe.check(probe.requests[4].kind==="desktop" && probe.requests[4].desktopId==="google-chrome.desktop","empty override did not fall back to normal launcher");
                field.forceActiveFocus();for(const c of "google-chrome-stable --new-window")driver.keyClick(c,Qt.NoModifier,1);
            }else{
                probe.check(probe.shortcut.repeatCommand==="google-chrome-stable --new-window","repeat editor lost text");
                inputScope.forceActiveFocus();driver.keyClick(Qt.Key_Return,Qt.ShiftModifier,1);
                probe.check(probe.requests[5].command===probe.shortcut.repeatCommand,"edited override was not used");
                driver.keyClick(Qt.Key_Left,Qt.NoModifier,1);driver.keyClick(Qt.Key_PageDown,Qt.NoModifier,1);driver.keyClick(Qt.Key_Escape,Qt.NoModifier,1);
                probe.check(probe.navigation===1 && probe.pages===1 && probe.closed===1,"navigation keys regressed");
                probe.check(probe.shortcut.kind==="desktop" && probe.shortcut.row===5 && probe.shortcut.column===2 && probe.running()===1,"repeat launch changed pin identity, coordinates or running state");
                const count=probe.requests.length;
                driver.mousePress(hit,30,30,Qt.LeftButton,Qt.ShiftModifier,1);
                driver.mouseRelease(hit,30,30,Qt.LeftButton,Qt.NoModifier,1);
                probe.check(probe.requests.length===count+1 && probe.flags[probe.flags.length-1]===true,"released Shift before button lost repeat intent");
                driver.mouseClick(hit,30,30,Qt.LeftButton,Qt.NoModifier,1);
                probe.check(probe.flags[probe.flags.length-1]===false,"Shift latch leaked into next click");
                inputScope.forceActiveFocus();
                for(const key of [Qt.Key_W,Qt.Key_A,Qt.Key_S,Qt.Key_D])driver.keyClick(key,Qt.NoModifier,1);
                probe.check(probe.navigation===5,"WASD did not navigate");
                const focused=probe.focused;driver.keyClick(Qt.Key_Space,Qt.NoModifier,1);
                probe.check(probe.focused===focused+1,"Space did not launch/focus");
                driver.keyClick(Qt.Key_Space,Qt.ShiftModifier,1);
                probe.check(probe.flags[probe.flags.length-1]===true,"Shift Space lost repeat flag");
                console.log("SHIFT_LAUNCH_SMOKE_OK");Qt.quit();
            }
            probe.stage++;
        }
    }
}
