import QtQuick
import Quickshell
import QtTest
import "../qml"

ShellRoot {
    id: test
    property int stage: 0
    property int applied: 0
    property var currentTarget: ({kind:"folder"})
    property var grid: null
    property var cachedIcons:null
    IconPicker {
        id: picker
        catalogCommand: ["python3",Quickshell.shellPath("icon-catalog-probe.py")]
        onChosen: value => { test.check(value.startsWith("file:"),"wrong icon override"); test.currentTarget.customIcon = value; test.applied++; }
    }
    QtObject {
        id: fakeController
        property var config: ({version:1,appearance:{columns:3,rows:12,iconSize:48,spacing:12,opacity:0.95,radius:16,autoTheme:true,background:"#1a1b26",foreground:"#c0caf5",accent:"#7aa2f7"},behavior:{toggleKey:"SUPER + Z",settingsKey:"SUPER + SHIFT + Z",edgeWidth:2,edgeStart:0,edgeEnd:100,openDelay:150,hideDelay:300,animationDuration:180,autostart:true,blockFullscreen:true},pages:[{id:"main",items:[]}]})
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
    function check(condition,message) { if (!condition) { console.error(message); Qt.exit(1); throw new Error(message); } }
    function find(item,name) {
        if (item.objectName===name) return item;
        for (const child of (item.children || [])) { const result=find(child,name); if (result) return result; }
        return null;
    }
    function click(item) { driver.mouseClick(item,item.width/2,item.height/2,Qt.LeftButton,Qt.NoModifier,1); }
    Timer {
        running: true; repeat: true; interval: 150
        onTriggered: {
            if (test.stage===0) picker.openFor(test.currentTarget);
            else if (test.stage===1) {
                if (picker.busy || picker.filtered.length!==1000) return;
                test.grid=test.find(picker.contentItem,"iconGrid");
                const count=test.grid.contentItem.children.filter(child => child.objectName==="iconTile").length;
                test.check(count>0 && count<100,"picker eagerly instantiated its full catalog");
                const search=test.find(picker.contentItem,"iconSearch"); search.forceActiveFocus();
                for (const key of "folder") driver.keyClick(key,Qt.NoModifier,1);
            } else if (test.stage===2) {
                if (picker.filtered.length!==1) return;
                test.cachedIcons=picker.icons;
                const tile=test.grid.itemAtIndex(0);
                driver.mouseDoubleClickSequence(tile,tile.width/2,tile.height/2,Qt.LeftButton,Qt.NoModifier,1);
            } else if (test.stage===3) {
                test.check(test.applied===1 && !picker.visible && test.currentTarget.customIcon.startsWith("file:"),"double click did not confirm folder icon");
                test.currentTarget={kind:"command"}; picker.openFor(test.currentTarget);
                test.check(picker.catalogLoaded && picker.icons===test.cachedIcons && !picker.busy,"reopening picker rescanned a completed catalog");
            } else if (test.stage===4) {
                if (picker.busy || picker.filtered.length!==1) return;
                test.click(test.grid.itemAtIndex(0));
            } else if (test.stage===5) {
                test.click(test.find(picker.contentItem,"applyIcon"));
            } else if (test.stage===6) {
                test.check(test.applied===2 && !picker.visible,"apply did not confirm command icon");
                test.currentTarget={kind:"desktop"}; picker.openFor(test.currentTarget);
            } else if (test.stage===7) {
                if (picker.busy) return;
                const search=test.find(picker.contentItem,"iconSearch"); search.forceActiveFocus();
                driver.keyClick(Qt.Key_A,Qt.ControlModifier,1); driver.keyClick(Qt.Key_Backspace,Qt.NoModifier,1);
                const category=test.find(picker.contentItem,"iconCategory"); category.forceActiveFocus();
                for (let index=0;index<3;index++) driver.keyClick(Qt.Key_Down,Qt.NoModifier,1);
            } else if (test.stage===8) {
                if (picker.filtered.length!==1) return;
                test.check(picker.filtered[0].category==="devices","category filter failed");
                test.click(test.grid.itemAtIndex(0));
                test.click(test.find(picker.contentItem,"applyIcon"));
            } else if (test.stage===9) {
                test.check(test.applied===3 && !picker.visible,"shared picker did not apply desktop icon");
                settings.showSettings(); settings.put(0,{kind:"folder",name:"folder",path:"/tmp"},-1);
                settings.iconPicker.catalogCommand = picker.catalogCommand;
                test.find(settings.contentItem,"itemEditor").chooseIcon();
            } else if (test.stage===10) {
                if (settings.iconPicker.busy || settings.iconPicker.filtered.length!==1000) return;
                test.grid=test.find(settings.iconPicker.contentItem,"iconGrid");
                test.click(test.grid.itemAtIndex(0));
            } else if (test.stage===11) {
                test.click(test.find(settings.iconPicker.contentItem,"applyIcon"));
            } else {
                test.check(!settings.iconPicker.visible && settings.itemAt(0).customIcon.startsWith("file:"),"picker edited a detached copy instead of the selected draft item");
                test.find(settings.contentItem,"itemEditor").chooseIcon();
                settings.showSettings();
                test.check(!settings.iconPicker.visible && settings.itemAt(0).kind==="folder","settings reopen left its picker blocking the parent or discarded the draft");
                console.log("ICON_PICKER_SMOKE_OK"); Qt.quit();
            }
            test.stage++;
        }
    }
}
