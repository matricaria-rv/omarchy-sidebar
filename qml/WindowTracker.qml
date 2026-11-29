import QtQuick
import Quickshell
import Quickshell.Hyprland
import "WindowMatch.js" as WindowMatch

QtObject {
    id: tracker
    property var manager: Hyprland
    property var desktopEntries: DesktopEntries.applications.values
    property int focusTimeout:1500
    readonly property var catalog: desktopEntries.map(e=>({id:e.id,startupClass:e.startupClass}))
    readonly property var windows: manager.toplevels.values.map(t=> {
        const ipc=t.lastIpcObject || {};
        return {address:WindowMatch.address(t.address),class:ipc.class||"",initialClass:ipc.initialClass||"",appId:t.wayland ? t.wayland.appId : "",mapped:ipc.mapped,focusHistoryID:ipc.focusHistoryID};
    })
    readonly property var identities: WindowMatch.catalogIndex(catalog)
    property var history: ({})
    property int serial: 0
    property string pending: ""
    signal failed(string message)
    function hasWindow(entry) {return WindowMatch.matches(entry,identities,windows).length>0;}
    function matching(entry) { return WindowMatch.ordered(WindowMatch.matches(entry,identities,windows),history); }
    function activate(entry) {
        const found=matching(entry);
        if(!found.length) { failed("Вікно вже закрите; повторіть запуск ярлика."); return; }
        pending=found[0].address;
        console.info("window focus requested address="+pending);
        manager.dispatch(WindowMatch.focusRequest(pending,manager.usingLua));
        verify.restart();
        recordActive();
    }
    function recordActive() {
        const active=manager.activeToplevel;
        if(!active) return;
        const addr=WindowMatch.address(active.address), next={};
        for(const w of windows) if(history[w.address]) next[w.address]=history[w.address];
        next[addr]=++serial; history=next;
        if(pending && pending===addr) { console.info("window focus confirmed address="+addr);pending="";verify.stop(); }
    }
    property Connections eventConnection: Connections {
        target: tracker.manager
        function onActiveToplevelChanged() { tracker.recordActive(); }
        function onRawEvent(event) {
            if(["openwindow","closewindow"].includes(event.name)) refresh.restart();
            else if(["windowtitlev2","windowtitle"].includes(event.name) && tracker.windows.some(w=>!w.class && !w.appId)) refresh.restart();
        }
    }
    property Timer refreshTimer: Timer { id: refresh; interval:100; onTriggered: tracker.manager.refreshToplevels() }
    property Timer verification: Timer { id: verify; interval:tracker.focusTimeout; onTriggered: { if(tracker.pending) { tracker.failed("Hyprland не підтвердив активацію вікна "+tracker.pending);tracker.pending=""; } } }
    Component.onCompleted: recordActive()
}
