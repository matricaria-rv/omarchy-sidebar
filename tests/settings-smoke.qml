import QtQuick
import Quickshell
import "../qml"

ShellRoot {
    QtObject {
        id: fakeController
        property var config: ({version:1,appearance:{columns:3,rows:12,iconSize:48,spacing:12,opacity:0.95,radius:16,autoTheme:true,background:"#1a1b26",foreground:"#c0caf5",accent:"#7aa2f7"},behavior:{toggleKey:"SUPER + Z",settingsKey:"SUPER + SHIFT + Z",edgeWidth:2,edgeStart:0,edgeEnd:100,openDelay:150,hideDelay:300,animationDuration:180,autostart:true,blockFullscreen:true},pages:[{id:"main",items:[]}]})
        property color background: "#1a1b26"
        property color foreground: "#c0caf5"
        property color accent: "#7aa2f7"
        property string error: ""
        property string saveStatus: ""
        property int closeCount: 0
        function close() { closeCount++; }
        function save(value) {}
    }
    Settings { id: settings; controller: fakeController }
    Timer {
        running: true; interval: 100
        onTriggered: {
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
            console.log("SETTINGS_SMOKE_OK");
            Qt.quit();
        }
    }
}
