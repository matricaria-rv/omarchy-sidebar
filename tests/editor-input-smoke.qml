import QtQuick
import Quickshell
import QtTest
import "../qml"

ShellRoot {
    id: test
    property int stage: 0
    property var canvas: null
    property string createdId: ""
    property string coordinates: ""
    property real initialHeight: 0
    QtObject {
        id: fakeController
        property var config: ({version:1,appearance:{columns:3,rows:12,iconSize:48,spacing:12,opacity:0.95,radius:16,autoTheme:true,background:"#1a1b26",foreground:"#c0caf5",accent:"#7aa2f7"},behavior:{toggleKey:"SUPER + Z",settingsKey:"SUPER + SHIFT + Z",edgeWidth:2,edgeStart:0,edgeEnd:100,openDelay:150,hideDelay:300,animationDuration:180,autostart:true,blockFullscreen:true},pages:[{id:"main",items:[{kind:"command",name:"kept",command:"true",row:0,column:0}]}]})
        property color foreground: "#c0caf5"
        property color background: "#1a1b26"
        property color accent: "#7aa2f7"
        property string error: ""
        property string saveStatus: ""
        function close() {}
        function save(config) {}
    }
    Settings { id: settings; controller: fakeController }
    TestCase { id: driver; when: false }
    function find(item, name) {
        if (item.objectName === name) return item;
        for (const child of (item.children || [])) { const result = find(child,name); if (result) return result; }
        return null;
    }
    function check(condition, message) { if (!condition) { console.error(message); Qt.exit(1); throw new Error(message); } }
    function point(row, insideCell) { return canvas.contentSurface.mapToItem(canvas,80, insideCell ? 20 : row*canvas.pitch-canvas.gapSize/2); }
    function move(row, insideCell) { const p=point(row,insideCell); driver.mouseMove(canvas,p.x,p.y,1); }
    function click(row, button) { const p=point(row,false); driver.mouseClick(canvas,p.x,p.y,button || Qt.LeftButton,Qt.NoModifier,1); }
    Timer {
        running: true; repeat: true; interval: 100
        onTriggered: {
            if (test.stage === 0) {
                settings.showSettings();
                test.canvas=test.find(settings.contentItem,"gridEditor");
                test.check(!!test.canvas,"grid missing");
                test.coordinates=JSON.stringify(settings.draft.pages[0].items);
                test.initialHeight=test.canvas.height;
                const button=test.find(settings.contentItem,"separatorPlacementButton");
                driver.mouseClick(button,button.width/2,button.height/2,Qt.LeftButton,Qt.NoModifier,1);
                test.check(settings.placing && settings.separators.length===0,"placement button created an item");
                test.move(1,false);
            } else if (test.stage === 1) {
                test.check(test.canvas.previewVisible,"gap hover did not show preview");
                test.move(1,true);
            } else if (test.stage === 2) {
                test.check(!test.canvas.previewVisible,"cell hover kept preview");
                test.click(2);
            } else if (test.stage === 3) {
                test.check(settings.separators.length===1 && !settings.placing,"gap click did not confirm");
                test.createdId=settings.selectedSeparatorId;
                test.check(settings.separatorById(test.createdId).position===2,"wrong gap position");
                settings.selectCell(0);
                test.click(2,Qt.RightButton);
            } else if (test.stage === 4) {
                const action=test.canvas.activeMenu ? test.canvas.activeMenu.itemAt(1) : null;
                test.check(!!action && action.visible,"separator context menu missing");
                driver.mouseClick(action,action.width/2,action.height/2,Qt.LeftButton,Qt.NoModifier,1);
            } else if (test.stage === 5) {
                test.check(settings.separators.length===0,"context delete left stale model");
                test.check(JSON.stringify(settings.draft.pages[0].items)===test.coordinates,"delete changed icon coordinates");
                test.check(test.canvas.height===test.initialHeight,"properties resized grid height");
                settings.addSeparator(); test.move(1,false);
                driver.keyClick(Qt.Key_Escape,Qt.NoModifier,1);
            } else if (test.stage === 6) {
                test.check(!settings.placing && settings.separators.length===0,"Esc did not cancel placement");
                settings.addSeparator(); test.click(1);
            } else if (test.stage === 7) {
                test.createdId=settings.selectedSeparatorId;
                settings.editingEntry.length=45; settings.editingEntry.offset=4; settings.revision++;
                test.click(1,Qt.RightButton);
            } else if (test.stage === 8) {
                const action=test.canvas.activeMenu ? test.canvas.activeMenu.itemAt(0) : null;
                test.check(!!action && action.visible,"move context menu missing");
                driver.mouseClick(action,action.width/2,action.height/2,Qt.LeftButton,Qt.NoModifier,1);
            } else if (test.stage === 9) {
                test.check(settings.placing && settings.movingSeparatorId===test.createdId,"move mode missing");
                settings.draft.appearance.iconSize=64; settings.revision++;
                Qt.callLater(()=>{
                    const view=test.canvas.scroll.contentItem as Flickable;
                    view.contentY=7*test.canvas.pitch-test.canvas.height/2;
                    Qt.callLater(()=>test.move(7,false));
                });
            } else if (test.stage === 10) {
                const p=test.point(7,false),view=test.canvas.scroll.contentItem as Flickable;
                test.check(test.canvas.previewVisible && test.canvas.hoverGap===7,"scroll/size gap hover failed: point="+p+" bounds="+test.canvas.width+","+test.canvas.height+" content="+view.contentX+","+view.contentY+" gap="+test.canvas.hoverGap+" pitch="+test.canvas.pitch);
                test.check(settings.separatorById(test.createdId).position===1,"move changed JSON before confirmation");
                test.click(7);
            } else if (test.stage === 11) {
                const entry=settings.separatorById(test.createdId);
                test.check(entry.position===7 && entry.length===45 && entry.offset===4,"move lost style or identity");
                test.check(JSON.stringify(settings.draft.pages[0].items)===test.coordinates,"move changed icon coordinates");
                settings.draft.appearance.side="top"; settings.revision++;
            } else if (test.stage === 12) {
                test.check(test.canvas.sideways && test.canvas.columns===12 && test.canvas.rows===3,"horizontal block geometry failed");
                const view=test.canvas.scroll.contentItem as Flickable; view.contentY=0; view.contentX=3*test.canvas.pitch;
                const point=test.canvas.contentSurface.mapToItem(test.canvas,4*test.canvas.pitch+(test.canvas.blockSpacing-test.canvas.gapSize)+20,20);
                driver.mouseClick(test.canvas,point.x,point.y,Qt.LeftButton,Qt.NoModifier,1);
            } else if (test.stage === 13) {
                test.check(settings.cell===10,"horizontal click did not invert to canonical cell");
                settings.put(settings.cell,{kind:"folder",name:"horizontal",path:"/tmp"},-1);
                test.check(settings.itemAt(10).row===3 && settings.itemAt(10).column===1,"horizontal add rewrote base coordinates");
                test.coordinates=JSON.stringify(settings.draft.pages[0].items);
                settings.addSeparator();
                const point=test.canvas.contentSurface.mapToItem(test.canvas,3*test.canvas.pitch+(test.canvas.blockSpacing-test.canvas.gapSize)+30,test.canvas.pitch-test.canvas.gapSize/2);
                driver.mouseMove(test.canvas,point.x,point.y,1);
                driver.mouseClick(test.canvas,point.x,point.y,Qt.LeftButton,Qt.NoModifier,1);
            } else if (test.stage === 14) {
                test.check(settings.editingEntry.position===4,"horizontal separator placement did not map its block");
                const view=test.canvas.scroll.contentItem as Flickable; view.contentX=0;
                driver.mouseWheel(test.canvas,100,40,0,-120,Qt.NoButton,Qt.NoModifier,1);
            } else if (test.stage === 15) {
                const view=test.canvas.scroll.contentItem as Flickable;
                test.check(view.contentX>0,"horizontal wheel did not scroll along the edge");
                for(const side of ["bottom","left","right"]) { settings.draft.appearance.side=side;settings.revision++;test.check(test.canvas.sideways===(side==="bottom"),"side projection did not update"); }
                test.check(JSON.stringify(settings.draft.pages[0].items)===test.coordinates,"orientation changed canonical data");
                console.log("EDITOR_INPUT_SMOKE_OK"); Qt.quit();
            }
            test.stage++;
        }
    }
}
