//@ pragma AppId org.omarchy.Sidebar
import QtQuick
import Quickshell
import Quickshell.Io
import "../qml"

ShellRoot {
    id: test
    property int step: 0
    BackendProcess {
        id: backend
        running: true
        onStarted: {
            if (Quickshell.appId !== "org.omarchy.Sidebar") throw new Error("wrong application ID");
            if (!command[1].startsWith("/") || command[1].includes("qrc:")) throw new Error("backend path is not a filesystem path");
            write(JSON.stringify({action: "load"}) + "\n");
        }
        stdout: SplitParser {
            onRead: data => {
                const reply = JSON.parse(data);
                if (reply.error) throw new Error(reply.error);
                if (test.step === 0) {
                    if (reply.config.appearance.columns !== Number(Quickshell.env("SIDEBAR_SMOKE_INITIAL_COLUMNS") || "3")) throw new Error("default load failed");
                    reply.config.appearance.columns = 4;
                    reply.config.pages[0].items = [{kind:"folder",name:"Кирилиця #?%",path:Quickshell.env("SIDEBAR_SMOKE_FOLDER"),row:2,column:1,customIcon:Quickshell.env("SIDEBAR_SMOKE_ICON")}];
                    reply.config.pages[0].separators = [{kind:"separator",position:2,length:70,opacity:0.4}];
                    test.step = 1;
                    backend.write(JSON.stringify({action:"save",config:reply.config}) + "\n");
                } else if (test.step === 1) {
                    if (reply.action !== "save" || reply.config.appearance.columns !== 4) throw new Error("save failed");
                    if (!reply.config.pages[0].items[0].customIcon.startsWith("icons/") || !reply.iconRoot.startsWith("file:")) throw new Error("icon import failed");
                    test.step = 2;
                    backend.write(JSON.stringify({action:"load"}) + "\n");
                } else {
                    if (reply.config.appearance.columns !== 4) throw new Error("reload failed");
                    if (reply.config.pages[0].items[0].path !== Quickshell.env("SIDEBAR_SMOKE_FOLDER") || reply.config.pages[0].separators[0].length !== 70) throw new Error("v0.3 data reload failed");
                    console.log("BACKEND_SMOKE_OK");
                    Qt.quit();
                }
            }
        }
    }
}
