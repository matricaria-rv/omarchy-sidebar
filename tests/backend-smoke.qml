import QtQuick
import Quickshell
import Quickshell.Io

ShellRoot {
    id: test
    property int step: 0
    Process {
        id: backend
        command: ["python3", decodeURIComponent(Qt.resolvedUrl("./backend.py").toString().replace("file://", ""))]
        stdinEnabled: true
        running: true
        onStarted: write(JSON.stringify({action: "load"}) + "\n")
        stdout: SplitParser {
            onRead: data => {
                const reply = JSON.parse(data);
                if (reply.error) throw new Error(reply.error);
                if (test.step === 0) {
                    if (reply.config.appearance.columns !== 3) throw new Error("default load failed");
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
