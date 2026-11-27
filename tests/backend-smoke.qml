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
                    test.step = 1;
                    backend.write(JSON.stringify({action:"save",config:reply.config}) + "\n");
                } else if (test.step === 1) {
                    if (reply.action !== "save" || reply.config.appearance.columns !== 4) throw new Error("save failed");
                    test.step = 2;
                    backend.write(JSON.stringify({action:"load"}) + "\n");
                } else {
                    if (reply.config.appearance.columns !== 4) throw new Error("reload failed");
                    console.log("BACKEND_SMOKE_OK");
                    Qt.quit();
                }
            }
        }
    }
}
