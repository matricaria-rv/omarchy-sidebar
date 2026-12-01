import QtQuick
import Quickshell
import QtTest
import "../qml"
import "../qml/Pages.js" as Pages

ShellRoot {
    id:test
    property int stage:0
    property string secondId:""
    property string copyId:""
    property string kept:""
    property int focusErrors:0
    ErrorStore {id:notices}
    QtObject {
        id:fakeController
        property var config:({version:1,appearance:{columns:3,rows:12,iconSize:48,spacing:12,blockSpacing:48,opacity:0.95,radius:0,autoTheme:true,background:"#222222",foreground:"#eeeeee",accent:"#dd8844"},behavior:{toggleKey:"SUPER + ALT + Z",settingsKey:"SUPER + ALT + F10",edgeWidth:2,edgeStart:0,edgeEnd:100,openDelay:150,hideDelay:300,animationDuration:180,autostart:true,blockFullscreen:true,rememberPage:true,startPageId:"main"},pages:[{id:"main",name:"Головна",items:[{kind:"command",name:"A",command:"true",row:0,column:0},{kind:"folder",name:"B",path:"/tmp",row:4,column:2}]}]})
        property color foreground:"#eeeeee"
        property color background:"#222222"
        property color accent:"#dd8844"
        property string error:""
        property string saveStatus:""
        property string activePageId:"main"
        property var errors:notices
        property bool runtimeReady:true
        property bool backendRunning:true
        property int backendRestarts:0
        signal auxiliaryResponse(var result)
        function close(){}
        function save(config){}
        function reportError(message){notices.add(message);}
        function clearErrors(){notices.clear();}
        function request(action,value){if(action==="diagnostics") auxiliaryResponse({action:action,diagnostics:{version:"0.5.0",logs:[]}});return true;}
    }
    QtObject {id:w1;property string address:"0x11";property var lastIpcObject:({class:"Editor",initialClass:"Editor",mapped:true,focusHistoryID:2});property QtObject wayland:QtObject{property string appId:"org.editor"}}
    QtObject {id:w2;property string address:"0x22";property var lastIpcObject:({class:"Editor",mapped:true,focusHistoryID:0});property var wayland:null}
    QtObject {id:fakeModel;property var values:[w1,w2]}
    QtObject {
        id:fakeManager
        property var toplevels:fakeModel
        property var activeToplevel:null
        property bool usingLua:true
        property string command:""
        property int refreshes:0
        signal rawEvent(var event)
        function dispatch(request){command=request;}
        function refreshToplevels(){refreshes++;}
    }
    WindowTracker {id:tracker;manager:fakeManager;desktopEntries:[{id:"org.editor",startupClass:"Editor"}];onFailed:message=>test.focusErrors++}
    PageState {id:state;config:fakeController.config;restoredId:"main"}
    Settings {id:settings;controller:fakeController}
    SeparatorLine {id:line;entry:settings.separators[0]||({});revision:settings.revision;areaWidth:300;pitch:60;gap:24;blockSpacing:48;themeColor:fakeController.accent;foregroundColor:fakeController.foreground}
    RunningIndicator {id:runningMark;iconSize:48;appearance:({});themeAccent:fakeController.accent}
    TestCase {id:driver;when:false}
    function find(item,name){if(item.objectName===name)return item;for(const child of (item.children||[])){const result=find(child,name);if(result)return result;}return null;}
    function check(value,message){if(!value){console.error(message);Qt.exit(1);throw new Error(message);}}
    Timer {
        running:true;repeat:true;interval:150
        onTriggered:{
            if(test.stage===0){
                test.check(state.activeId==="main","initial runtime page not chosen");
                settings.showSettings();test.kept=JSON.stringify(settings.draftPage.items);
                test.check(!settings.dirty,"initial draft incorrectly dirty");
                test.secondId=Pages.create(settings.draft,"Work");settings.revision++;settings.selectDraftPage(test.secondId);
                test.check(settings.itemAt(0)===null,"previous page item leaked into grid");
                settings.put(1,{kind:"folder",name:"new",path:"/tmp"},-1);
                test.check(settings.draftPage.items[0].row===0 && settings.draftPage.items[0].column===1,"page coordinates wrong");
                test.copyId=Pages.duplicate(settings.draft,test.secondId);settings.revision++;
                settings.selectDraftPage("main");test.check(JSON.stringify(settings.draftPage.items)===test.kept,"page operations changed pins");
                settings.selectCell(0);settings.transferSelected(test.secondId,true);
                test.check(settings.draft.pages.find(p=>p.id===test.secondId).items.length===2,"copy to page failed");
                fakeController.config=JSON.parse(JSON.stringify(settings.draft));
            }else if(test.stage===1){
                state.choose("main");state.selected=1;state.choose(test.secondId);test.check(state.selected>=0,"new page selection missing");state.choose("main");test.check(state.selected===1,"page selection not restored");
                const canvas=test.find(settings.contentItem,"gridEditor");canvas.forceActiveFocus();
                driver.keyClick(Qt.Key_PageDown,Qt.NoModifier,1);test.check(settings.editPageId===test.secondId,"Page Down did not switch editor page");
                driver.mouseWheel(canvas,70,30,0,120,Qt.NoButton,Qt.ShiftModifier,1);test.check(settings.editPageId==="main","Shift wheel did not switch editor page");
                settings.addSeparator();test.check(settings.separators.length===0,"preview entered JSON");settings.confirmPlacement(3);
                const editor=test.find(settings.contentItem,"itemEditor");
                editor.update("displayMode","lineText");editor.update("text","ПРОЄКТИ з довгою назвою");editor.update("textOpacity",0.9);editor.update("opacity",0.2);editor.update("fontSize",20);
                test.check(line.lineOpacity===0.2 && line.opacity===1,"text and line opacity not independent");
                test.check(line.height>=28,"text exceeded row gap");line.sideways=true;
                test.check(line.geometry.vertical && line.width>=48,"vertical header exceeded block gap");
                const label=test.find(line,"separatorText");test.check(label.rotation===0 && label.width<=line.width,"vertical header rotated or overlaps block");
                test.check(tracker.matching({kind:"desktop",desktopId:"org.editor"}).length===2,"reactive window matching failed");
                tracker.activate({kind:"desktop",desktopId:"org.editor"});
                test.check(fakeManager.command==='hl.dsp.focus({ window = "address:0x22" })',"MRU Lua activation wrong");
                fakeManager.activeToplevel=w2;
            }else if(test.stage===2){
                test.check(tracker.pending==="" && test.focusErrors===0,"reactive focus confirmation failed");
                fakeModel.values=[w1];fakeManager.rawEvent({name:"closewindow"});
                test.check(tracker.matching({kind:"desktop",desktopId:"org.editor"}).length===1,"closed window remained matched");
                fakeController.accent="#44aadd";test.check(runningMark.color.toString()==="#44aadd" && line.color.toString()==="#44aadd","theme accent not reactive");
                test.check(runningMark.width===48 && runningMark.height===48,"running indicator defaults wrong");
                const changed=JSON.parse(JSON.stringify(fakeController.config));changed.pages[0].items.reverse();fakeController.config=changed;
                test.find(settings.contentItem,"mainTabs").currentIndex=3;
            }else if(test.stage===3){
                test.check(state.page.items[state.selected].row===4 && state.selected===0,"selection did not follow its canonical cell after model reorder: "+state.selected+" "+JSON.stringify(state.selections)+" "+JSON.stringify(state.page.items));
                test.check(fakeManager.refreshes===1,"event refresh not coalesced");
                const button=test.find(settings.contentItem,"testErrorButton");driver.mouseClick(button,button.width/2,button.height/2,Qt.LeftButton,Qt.NoModifier,1);
                const longButton=test.find(settings.contentItem,"longErrorButton");driver.mouseClick(longButton,longButton.width/2,longButton.height/2,Qt.LeftButton,Qt.NoModifier,1);
            }else if(test.stage===4){
                test.check(notices.count===2 && notices.latest.includes("Довгий шлях"),"test error buttons failed");
                const button=test.find(settings.contentItem,"clearErrorsButton");driver.mouseClick(button,button.width/2,button.height/2,Qt.LeftButton,Qt.NoModifier,1);
                tracker.focusTimeout=100;tracker.activate({kind:"desktop",desktopId:"org.editor"});
            }else{
                test.check(notices.count===0,"diagnostic clear failed");
                test.check(test.focusErrors===1 && tracker.pending==="","unconfirmed focus was not reported");
                test.check(JSON.stringify(settings.draft.pages[0].items)===test.kept,"diagnostics changed config");
                console.log("V05_SMOKE_OK");Qt.quit();
            }
            test.stage++;
        }
    }
}
