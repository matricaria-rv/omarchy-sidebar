//@ pragma AppId org.omarchy.Sidebar
pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import "Navigation.js" as Navigation
import "GridLayout.js" as GridLayout

ShellRoot {
    id: app
    readonly property bool ready: config !== null && backend.running && backend.healthy
    property var config: null
    property var theme: ({background: "#1a1b26", foreground: "#c0caf5", accent: "#7aa2f7"})
    property string error: ""
    property bool backendFault: false
    property string saveStatus: ""
    property string activeScreen: ""
    property string mode: "hidden"
    property int selected: -1
    property string iconRoot: ""
    property string lastLaunchMode: "hidden"
    property alias errors: errorState
    ErrorStore { id: errorState }
    onErrorChanged: { if (error) errorState.add(error); }
    function reportError(message) { if (error === message) errorState.add(message); else error = message; }
    function clearErrors() { errorState.clear(); error = ""; }
    readonly property var appearance: config ? config.appearance : ({})
    readonly property var behavior: config ? config.behavior : ({})
    readonly property var items: config ? config.pages[0].items : []
    readonly property var separators: config ? (config.pages[0].separators || []) : []
    readonly property bool sideways: GridLayout.horizontal(appearance.side || "right")
    readonly property var viewSize: GridLayout.dimensions(appearance.columns || 3,appearance.rows || 12,sideways)
    readonly property var visualItems: GridLayout.items(items,appearance.columns || 3,sideways,appearance.rows || 12)
    readonly property color background: appearance.autoTheme ? theme.background : (appearance.background || "#1a1b26")
    readonly property color foreground: appearance.autoTheme ? theme.foreground : (appearance.foreground || "#c0caf5")
    readonly property color separatorForeground: theme.accent || accent
    readonly property real surfaceOpacity: appearance.followBarStyle ? (theme.opacity === undefined ? 1 : theme.opacity) : (appearance.opacity || 0.95)
    readonly property real surfaceRadius: appearance.followBarStyle ? (theme.radius || 0) : (appearance.radius || 0)
    readonly property int surfaceBorderWidth: appearance.borderWidth === undefined ? 1 : appearance.borderWidth
    readonly property color surfaceBorderColor: foreground
    readonly property color accent: appearance.autoTheme ? theme.accent : (appearance.accent || "#7aa2f7")
    function request(action, value) { return backend.send(action, value); }
    function save(value) { saveStatus = "Збереження…"; request("save", value); }
    function close() { mode = "hidden"; } // Hiding never stops either process.
    onModeChanged: console.info("sidebar mode=" + mode)
    function toggle() {
        if (mode === "keyboard") { close(); return; }
        if (!ready || !Quickshell.screens.length) return;
        const monitor = Hyprland.focusedMonitor;
        if (behavior.blockFullscreen && monitor && monitor.activeWorkspace && monitor.activeWorkspace.hasFullscreen) return;
        activeScreen = monitor ? monitor.name : Quickshell.screens[0].name;
        selected = Navigation.next(visualItems, -1, 1, 0, viewSize.columns, viewSize.rows);
        mode = "keyboard";
    }
    function launch(index) {
        var item = items[index];
        if (!item || item.kind === "separator") return;
        if (item.kind === "desktop") {
            const entry = DesktopEntries.byId(item.desktopId);
            if (!entry) { reportError("Програму видалено: " + item.name); return; }
        }
        lastLaunchMode = mode;
        request("launch", item);
        close();
    }
    BackendSession {
        id: backend
        onStarted: console.info("sidebar backend connection started")
        onFinished: (code, status) => { app.close(); }
        onFault: message => { app.backendFault = true; app.reportError(message); app.saveStatus = ""; }
        onResponse: result => {
            errorState.consumeEvents(result);
            if (result.error) {
                app.backendFault = false; app.reportError(result.error); app.saveStatus = "";
            }
            else {
                if (JSON.stringify(app.config) !== JSON.stringify(result.config)) app.config = result.config;
                app.theme = result.theme;
                app.iconRoot = result.iconRoot || "";
                app.backendFault = false;
                if (result.action === "save") { settingsWindow.acceptSaved(result.config); app.saveStatus = "Збережено."; app.error = ""; }
            }
        }
    }
    Timer { interval: 2000; running: backend.running; repeat: true; onTriggered: app.request("load", null) }
    IpcHandler {
        target: "sidebar"
        function toggle(): void { console.info("ipc received action=toggle"); app.toggle(); console.info("ipc toggle result mode=" + app.mode); }
        function settings(): string { console.info("ipc received action=settings"); return JSON.stringify(settingsWindow.showSettings()); }
        function hide(): void { console.info("ipc received action=hide"); app.close(); }
        function status(): string {
            console.info("ipc received action=status");
            return JSON.stringify({mode: app.mode, selected: app.selected, error: errorState.latest || app.error, errorCount: errorState.count, loaded: app.ready, settingsVisible: settingsWindow.visible, backendRestarts: backend.restartCount, recoveryStopped: backend.circuitOpen, version: "0.4.0"});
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
    Settings { id: settingsWindow; controller: app; iconRoot: app.iconRoot; separatorForeground: app.separatorForeground }
}
