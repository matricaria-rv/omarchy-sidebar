//@ pragma AppId org.omarchy.Sidebar
pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import "GridLayout.js" as GridLayout
import "Appearance.js" as Appearance
import "WindowMatch.js" as WindowMatch

ShellRoot {
    id: app
    readonly property bool ready: config !== null && backend.running && backend.healthy
    property var config: null
    property var theme: ({background: "#1a1b26", foreground: "#c0caf5", accent: "#7aa2f7"})
    property string error: ""
    property bool backendFault: false
    property string saveStatus: ""
    PanelSession {id:panelSession}
    property alias activeScreen:panelSession.activeScreen
    property alias mode:panelSession.mode
    property alias selected: pageState.selected
    property alias activePageId: pageState.activeId
    property alias backendRunning: backend.running
    property alias backendRestarts: backend.restartCount
    readonly property bool runtimeReady: ready
    property var unavailableFolders: []
    signal auxiliaryResponse(var result)
    PageState {
        id: pageState; config: app.config
        onChanged: pageId => { if(app.behavior.rememberPage) app.request("page-state",{pageId:pageId}); }
    }
    WindowTracker { id: windows; onFailed: message => app.reportError(message) }
    function selectPage(id) { pageState.choose(id); }
    function nextPage(delta) { pageState.step(delta); }
    function isRunning(item) { return windows.hasWindow(item); }
    function isUnavailable(item) { return item.kind==="desktop" ? !DesktopEntries.applications.values.some(e=>e.id===item.desktopId || e.id+".desktop"===item.desktopId || e.id===item.desktopId+".desktop") : item.kind==="folder" ? unavailableFolders.includes(item.path) : false; }
    property string iconRoot: ""
    property alias errors: errorState
    ErrorStore { id: errorState }
    onErrorChanged: { if (error) errorState.add(error); }
    function reportError(message) { if (error === message) errorState.add(message); else error = message; }
    function clearErrors() { errorState.clear(); error = ""; }
    readonly property var appearance: config ? Appearance.effective(config.appearance) : ({})
    readonly property var behavior: config ? config.behavior : ({})
    readonly property var items: config ? pageState.page ? pageState.page.items : [] : []
    readonly property var visibleEntries: items.map((entry,index)=>({entry:entry,sourceIndex:index})).filter(e=>e.entry.row<(appearance.rows||12) && e.entry.column<(appearance.columns||3))
    readonly property var separators: config ? (pageState.page ? (pageState.page.separators || []) : []) : []
    readonly property bool sideways: GridLayout.horizontal(appearance.side || "right")
    readonly property var viewSize: GridLayout.dimensions(appearance.columns || 3,appearance.rows || 12,sideways)
    readonly property var visualItems: GridLayout.items(items,appearance.columns || 3,sideways,appearance.rows || 12,(appearance.iconSize||48)+(appearance.spacing||0),appearance.spacing||0,appearance.blockSpacing===undefined?48:appearance.blockSpacing,separators)
    readonly property color background: appearance.autoTheme ? theme.background : (appearance.background || "#1a1b26")
    readonly property color foreground: appearance.autoTheme ? theme.foreground : (appearance.foreground || "#c0caf5")
    readonly property color separatorForeground: theme.accent || accent
    readonly property real surfaceOpacity: appearance.followBarStyle ? (theme.opacity === undefined ? 1 : theme.opacity) : (appearance.opacity || 0.95)
    readonly property real surfaceRadius: appearance.followBarStyle ? (theme.radius || 0) : (appearance.radius || 0)
    readonly property int surfaceBorderWidth: appearance.borderVisible===false ? 0 : appearance.borderWidth === undefined ? 1 : appearance.borderWidth
    readonly property color surfaceBorderColor: appearance.borderColor || foreground
    readonly property color accent: appearance.autoTheme ? theme.accent : (appearance.accent || "#7aa2f7")
    function request(action, value) { return backend.send(action, value); }
    function save(value) { saveStatus = "Збереження…"; request("save", value); }
    function close() { panelSession.close(); } // Hiding never stops either process.
    onModeChanged: {if(mode!=="hidden" && config && !behavior.rememberPage) pageState.initial();console.info("sidebar mode="+mode);}
    function toggle() {
        if (mode !== "hidden") { close(); return; }
        if (!ready || !Quickshell.screens.length) return;
        const monitor = Hyprland.focusedMonitor;
        if (behavior.blockFullscreen && monitor && monitor.activeWorkspace && monitor.activeWorkspace.hasFullscreen) return;
        openOnScreen(monitor ? monitor.name : Quickshell.screens[0].name);
    }
    function openOnScreen(name) {
        if(!ready)return;
        pageState.ensureSelection();panelSession.open(name);
    }
    function launch(index, forceNew) {
        var item = items[index];
        if (!item || item.kind === "separator") return;
        if(WindowMatch.shouldFocus(behavior.launchMode || "focus-shift",!!forceNew) && isRunning(item)) {
            close(); Qt.callLater(()=>windows.activate(item)); return;
        }
        const payload=WindowMatch.launchItem(item,!!forceNew);
        if (payload.kind === "desktop") {
            const entry = DesktopEntries.byId(payload.desktopId);
            if (!entry) { reportError("Програму видалено: " + item.name); return; }
        }
        request("launch", payload);
        close();
    }
    BackendSession {
        id: backend
        onStarted: console.info("sidebar backend connection started")
        onFinished: (code, status) => { app.close(); }
        onFault: message => { app.backendFault = true; app.reportError(message); app.saveStatus = "";app.auxiliaryResponse({action:"backend-failure",error:message}); }
        onResponse: result => {
            errorState.consumeEvents(result);
            if(!result.config && !result.error) { app.auxiliaryResponse(result); return; }
            if (result.error) {
                app.backendFault = false; app.reportError(result.error); app.saveStatus = "";app.auxiliaryResponse(result);
            }
            else {
                pageState.restoredId=result.lastPageId || "";
                if(JSON.stringify(app.unavailableFolders)!==JSON.stringify(result.unavailableFolders||[])) app.unavailableFolders=result.unavailableFolders||[];
                if (JSON.stringify(app.config) !== JSON.stringify(result.config)) app.config = result.config;
                app.theme = result.theme;
                app.iconRoot = result.iconRoot || "";
                app.backendFault = false;
                if(result.action==="archive-import") app.auxiliaryResponse(result);
                if (result.action === "save" || result.action === "archive-import") { settingsWindow.acceptSaved(result.config); app.saveStatus = result.notice || "Збережено."; app.error = ""; }
            }
        }
    }
    Timer { interval: 2000; running: backend.running; repeat: true; onTriggered: app.request("load", null) }
    IpcHandler {
        target: "sidebar"
        function toggle(): void { console.info("ipc received action=toggle"); app.toggle(); console.info("ipc toggle result mode=" + app.mode); }
        function settings(): string { console.info("ipc received action=settings"); return JSON.stringify(Object.assign(settingsWindow.showSettings(),{usingLua:Hyprland.usingLua})); }
        function hide(): void { console.info("ipc received action=hide"); app.close(); }
        function status(): string {
            console.info("ipc received action=status");
            return JSON.stringify({mode: app.mode, selected: app.selected, error: errorState.latest || app.error, errorCount: errorState.count, loaded: app.ready, settingsVisible: settingsWindow.visible, backendRestarts: backend.restartCount, recoveryStopped: backend.circuitOpen, activePageId: app.activePageId, version: "0.5.1"});
        }
    }
    Connections {
        target: Quickshell
        function onScreensChanged() {
            if (app.activeScreen && !Quickshell.screens.some(output => output.name === app.activeScreen)) app.close();
        }
    }
    Variants {
        model: Quickshell.screens
        delegate: Sidebar { required property var modelData; screen: modelData; controller: app }
    }
    Variants {
        model: Quickshell.screens
        delegate: CircularPanel {required property var modelData;screen:modelData;controller:app}
    }
    Settings { id: settingsWindow; controller: app; iconRoot: app.iconRoot; separatorForeground: app.separatorForeground; themeKey: JSON.stringify(app.theme) }
}
