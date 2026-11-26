pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import "Navigation.js" as Navigation

ShellRoot {
    id: app
    property bool refreshing: false
    readonly property bool ready: config !== null && backend.running
    property var config: null
    property var theme: ({background: "#1a1b26", foreground: "#c0caf5", accent: "#7aa2f7"})
    property string error: ""
    property string saveStatus: ""
    property string activeScreen: ""
    property string mode: "hidden"
    property int selected: -1
    readonly property var appearance: config ? config.appearance : ({})
    readonly property var behavior: config ? config.behavior : ({})
    readonly property var items: config ? config.pages[0].items : []
    readonly property color background: appearance.autoTheme ? theme.background : (appearance.background || "#1a1b26")
    readonly property color foreground: appearance.autoTheme ? theme.foreground : (appearance.foreground || "#c0caf5")
    readonly property color accent: appearance.autoTheme ? theme.accent : (appearance.accent || "#7aa2f7")
    function request(action, value) {
        if (!backend.running) { error = "Backend не працює. Перезапустіть панель."; return; }
        if (action === "load") {
            if (refreshing) return;
            refreshing = true;
        }
        backend.write(JSON.stringify({action: action, config: value}) + "\n");
    }
    function save(value) { saveStatus = "Збереження…"; request("save", value); }
    function close() { mode = "hidden"; }
    function toggle() {
        if (mode === "keyboard") { close(); return; }
        if (!ready || !Quickshell.screens.length) return;
        const monitor = Hyprland.focusedMonitor;
        if (behavior.blockFullscreen && monitor && monitor.activeWorkspace && monitor.activeWorkspace.hasFullscreen) return;
        activeScreen = monitor ? monitor.name : Quickshell.screens[0].name;
        selected = Navigation.next(items, -1, 1, 0, appearance.columns, appearance.rows);
        mode = "keyboard";
    }
    function launch(index) {
        var item = items[index];
        if (!item) return;
        if (item.kind === "desktop") {
            const entry = DesktopEntries.byId(item.desktopId);
            if (!entry) { error = "Програму видалено: " + item.name; return; }
            request("launch", item);
        } else Quickshell.execDetached(["/bin/sh", "-c", item.command]);
        close();
    }
    Process {
        id: backend
        command: ["python3", decodeURIComponent(Qt.resolvedUrl("../scripts/backend.py").toString().replace("file://", ""))]
        stdinEnabled: true
        running: true
        onStarted: { app.refreshing = false; app.request("load", null); }
        onExited: (exitCode, exitStatus) => {
            app.refreshing = false;
            app.close();
            app.error = "Backend завершився (код " + exitCode + "). Перезапустіть панель.";
        }
        stderr: SplitParser { onRead: data => console.warn("sidebar backend: " + data) }
        stdout: SplitParser {
            onRead: data => {
                try {
                    const result = JSON.parse(data);
                    if (result.action === "load" || result.error) app.refreshing = false;
                    if (result.error) { app.error = result.error; app.saveStatus = ""; }
                    else {
                        // Keep delegates stable during periodic reads of unchanged configuration.
                        if (JSON.stringify(app.config) !== JSON.stringify(result.config)) app.config = result.config;
                        app.theme = result.theme;
                        if (result.action !== "load") app.error = "";
                        if (result.action === "save") app.saveStatus = "Збережено.";
                    }
                } catch (e) { app.refreshing = false; app.error = String(e); }
            }
        }
    }
    Timer { interval: 2000; running: backend.running; repeat: true; onTriggered: app.request("load", null) }
    IpcHandler {
        target: "sidebar"
        function toggle(): void { app.toggle(); }
        function settings(): void { settingsWindow.showSettings(); }
        function hide(): void { app.close(); }
        function status(): string { return JSON.stringify({mode: app.mode, selected: app.selected, error: app.error, loaded: app.ready}); }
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
    Settings { id: settingsWindow; controller: app }
}
