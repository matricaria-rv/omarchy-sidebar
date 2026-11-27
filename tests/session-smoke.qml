import QtQuick
import Quickshell
import "../qml"

ShellRoot {
    id: test
    property string testMode: Quickshell.env("SIDEBAR_SESSION_MODE")
    property bool sawFailure: false
    FloatingWindow { id: idleWindow; visible: test.testMode === "idle"; implicitWidth: 100; implicitHeight: 100 }
    BackendSession {
        id: session
        command: ["python3", Quickshell.shellPath("../scripts/session-probe.py"), test.testMode]
        restartBaseDelay: 10
        maxRestarts: test.testMode === "hang" ? 0 : 3
        responseTimeout: 120
        onFault: message => { test.sawFailure = true; }
        onResponse: result => {
            if (test.testMode === "idle") { idleWindow.visible = false; idleTimer.start(); }
            if (test.testMode === "once") {
                if (session.restartCount !== 1 || !test.sawFailure || !session.healthy) throw new Error("recovery failed");
                session.shutdown();
                console.log("SESSION_RECOVERY_OK"); Qt.quit();
            }
        }
    }
    Timer {
        id: idleTimer; interval: 250
        onTriggered: {
            if (!session.running || !session.healthy || session.restartCount !== 0 || idleWindow.visible) throw new Error("hidden idle backend did not survive");
            session.shutdown(); console.log("SESSION_HIDDEN_ALIVE_OK"); Qt.quit();
        }
    }
    Timer {
        interval: 30; running: true; repeat: true
        onTriggered: {
            if ((test.testMode === "always" || test.testMode === "hang") && session.circuitOpen) {
                if (!test.sawFailure || session.running || session.pending !== 0) throw new Error("circuit breaker failed");
                if (test.testMode === "always" && session.restartCount !== 3) throw new Error("wrong retry bound");
                console.log("SESSION_CIRCUIT_OK"); Qt.quit();
            }
        }
    }
}
