import QtQuick
import Quickshell
import QtTest
import "../qml"

ShellRoot {
    id: test
    QtObject {
        id: fakeController
        property var config: ({version:1,appearance:{columns:3,rows:12,iconSize:48,spacing:12,opacity:0.95,radius:16,autoTheme:true,background:"#1a1b26",foreground:"#c0caf5",accent:"#7aa2f7"},behavior:{toggleKey:"SUPER + Z",settingsKey:"SUPER + SHIFT + Z",edgeWidth:2,edgeStart:0,edgeEnd:100,openDelay:150,hideDelay:300,animationDuration:180,autostart:true,blockFullscreen:true},pages:[{id:"main",items:[]}]})
        property color background: "#1a1b26"
        property color foreground: "#c0caf5"
        property color themeAccent: "#aabbcc"
        property color accent: "#7aa2f7"
        property string error: ""
        property string saveStatus: ""
        property int closeCount: 0
        function request(action,value){return true;}
        function close() { closeCount++; }
        function save(value) {}
    }
    Settings { id: settings; controller: fakeController; separatorForeground: fakeController.themeAccent }
    SeparatorLine { id: line; entry: settings.separators[0] || ({}); areaWidth: 300; pitch: 60; gap: 12; themeColor: settings.separatorForeground; revision: settings.revision }
    AppIcon { id: pngPreview; entry: ({kind:"folder",customIcon:Quickshell.env("SIDEBAR_SMOKE_PNG")}); width: 48; height: 48 }
    AppIcon { id: jpgPreview; entry: ({kind:"folder",customIcon:Quickshell.env("SIDEBAR_SMOKE_JPG")}); width: 48; height: 48 }
    AppIcon { id: svgPreview; entry: ({kind:"folder",customIcon:Quickshell.env("SIDEBAR_SMOKE_SVG")}); width: 48; height: 48 }
    function findEditor(item) {
        if (item.objectName === "itemEditor") return item;
        for (const child of (item.children || [])) { const match = findEditor(child); if (match) return match; }
        return null;
    }
    TestCase {id:driver;when:false}
    function find(item,name){if(item.objectName===name)return item;for(const child of(item.children||[])){const result=find(child,name);if(result)return result;}return null;}
    Timer {
        running: true; interval: 100
        onTriggered: {
            if (pngPreview.status !== Image.Ready || jpgPreview.status !== Image.Ready || svgPreview.status !== Image.Ready) throw new Error("local image preview did not decode");
            const config = fakeController.config;
            fakeController.config = null;
            if (settings.showSettings().visible) throw new Error("unloaded config was accepted");
            fakeController.config = config;
            if (!settings.showSettings().visible) throw new Error("settings did not open");
            settings.put(5, {kind:"command",name:"test",command:"true",icon:"application-x-executable"}, -1);
            if (settings.itemAt(5).name !== "test") throw new Error("placement failed");
            settings.put(8, settings.itemAt(5), 5);
            if (settings.itemAt(5) !== null || settings.itemAt(8).name !== "test") throw new Error("move failed");
            settings.put(2, {kind:"command",name:"other",command:"true"}, -1);
            settings.put(2, settings.itemAt(8), 8);
            if (settings.itemAt(8).name !== "other" || settings.itemAt(2).name !== "test") throw new Error("swap failed");
            settings.put(-1, {kind:"command",name:"invalid",command:"true"}, -1);
            if (settings.draft.pages[0].items.length !== 2) throw new Error("bounds failed");
            settings.minimized = true;
            const reopened = settings.showSettings();
            if (!reopened.visible || !reopened.reused || settings.minimized) throw new Error("existing settings not restored");
            if (settings.itemAt(2).name !== "test") throw new Error("reopening discarded draft");
            if (fakeController.closeCount !== 2) throw new Error("settings did not release panel focus");
            settings.remove(2);
            settings.remove(8);
            if (settings.itemAt(8) !== null) throw new Error("remove failed");
            settings.put(5, {kind:"folder",name:"Папка",path:"/tmp/Кирилиця #?%"}, -1);
            settings.cell = 5;
            const editor = test.findEditor(settings.contentItem);
            if (!editor) throw new Error("editor not instantiated");
            editor.update("name", "Нова назва");
            editor.update("customIcon", "folder-documents");
            if (settings.itemAt(5).name !== "Нова назва" || settings.itemAt(5).customIcon !== "folder-documents") throw new Error("folder editor failed");
            editor.resetIcon();
            if (settings.itemAt(5).customIcon !== undefined) throw new Error("icon reset failed");
            if (editor.folderFromUrl("file:///tmp/%D0%A2%D0%B5%D1%81%D1%82%20%23%3F%25") !== "/tmp/Тест #?%") throw new Error("dialog path decoding failed");
            const beforePlacement = JSON.stringify(settings.draft);
            settings.addSeparator();
            if (!settings.placing || settings.separators.length !== 0) throw new Error("separator created before confirmation");
            settings.previewSeparator(2);
            settings.cancelPlacement();
            if (JSON.stringify(settings.draft) !== beforePlacement) throw new Error("cancel or preview mutated JSON");
            settings.addSeparator(); settings.addSeparator();
            if (settings.placing || settings.separators.length !== 0) throw new Error("repeat button did not cancel");
            settings.addSeparator(); settings.confirmPlacement(1);
            const firstId = settings.selectedSeparatorId;
            if (!firstId) throw new Error("separator id missing");
            editor.update("length", 50);
            editor.update("position", 2.5);
            if (line.width !== 84 || line.y !== 143.5 || line.focus) throw new Error("separator geometry or focus failed");
            if (settings.itemAt(5).row !== 1 || settings.itemAt(5).column !== 2) throw new Error("separator moved icons");
            settings.addSeparator(); settings.confirmPlacement(2);
            if (settings.separators.length !== 2) throw new Error("multiple separators failed");
            settings.removeSelected();
            if (settings.separators.length !== 1) throw new Error("separator removal failed");
            settings.selectSeparator(firstId);
            settings.beginMove(firstId); settings.cancelPlacement();
            if (settings.separatorById(firstId).position !== 2.5) throw new Error("cancel move changed position");
            settings.beginMove(firstId); settings.confirmPlacement(4);
            if (settings.separatorById(firstId).position !== 4 || settings.separatorById(firstId).length !== 50) throw new Error("move changed identity or style");
            editor.update("autoColor", false); editor.update("color", "#112233");
            editor.update("opacity", 0.25);
            if (line.color.toString() !== "#112233" || line.opacity !== 0.25) throw new Error("manual color/opacity failed");
            editor.update("autoColor", true);
            fakeController.themeAccent = "#abcdef";
            if (line.color.toString() !== "#abcdef" || settings.separatorById(firstId).color !== "#112233") throw new Error("theme color did not update or manual color lost");
            editor.update("autoColor", false);
            if (line.color.toString() !== "#112233") throw new Error("manual color not restored");
            const saved = JSON.parse(JSON.stringify(settings.draft));
            saved.pages[0].items[0].customIcon = "icons/saved.png";
            settings.acceptSaved(saved);
            if (settings.draft.pages[0].items[0].customIcon !== "icons/saved.png") throw new Error("canonical saved icon not adopted");
            settings.cell = 5;
            settings.addFolder(false);
            if (settings.cell === 5 || settings.itemAt(5).name !== "Нова назва" || settings.itemAt(settings.cell).kind !== "folder") throw new Error("new folder replaced occupied cell");
            const nav=test.find(settings.contentItem,"mainTabs"),before=JSON.stringify(settings.draft);
            if(nav.count!==7)throw new Error("expected seven settings sections");
            for(let i=0;i<7;i++){nav.currentIndex=i;driver.wait(20);if(JSON.stringify(settings.draft)!==before)throw new Error("navigation changed draft");}
            console.log("SETTINGS_SMOKE_OK");
            Qt.quit();
        }
    }
}
