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
                const view=test.canvas.scroll.contentItem as Flickable;
                view.contentY=3*test.canvas.pitch;
                test.move(7,false);
            } else if (test.stage === 10) {
                test.check(test.canvas.previewVisible && test.canvas.hoverGap===7,"scroll/size gap hover failed");
                test.check(settings.separatorById(test.createdId).position===1,"move changed JSON before confirmation");
                test.click(7);
            } else {
                const entry=settings.separatorById(test.createdId);
                test.check(entry.position===7 && entry.length===45 && entry.offset===4,"move lost style or identity");
                test.check(JSON.stringify(settings.draft.pages[0].items)===test.coordinates,"move changed icon coordinates");
                console.log("EDITOR_INPUT_SMOKE_OK"); Qt.quit();
            }
            test.stage++;
        }
    }
}
