import QtQuick
import Quickshell.Io

QtObject {
    id: session
    property var command: [] // Test/diagnostic override; normal path belongs to BackendProcess.
    property bool autoStart: true
    property int maxRestarts: 3
    property int restartBaseDelay: 1000
    property int responseTimeout: 45000
    property int restartCount: 0
    property int pending: 0
    property bool pendingLoad: false
    property bool healthy: false
    property bool shuttingDown: false
    readonly property bool running: process.running
    readonly property bool circuitOpen: restartCount >= maxRestarts && !process.running && !restartTimer.running
    signal response(var result)
    signal fault(string message)
    signal started()
    signal finished(int code, int status)

    function send(action, value) {
        if (!process.running) { fault("Backend не працює; очікуйте відновлення або виконайте restart."); return false; }
        if (action === "load" && pendingLoad) return false;
        if (pending >= 8) { fault("Backend зайнятий: забагато запитів. Перевірте журнал."); return false; }
        if (action === "load") pendingLoad = true;
        pending++;
        if (!watchdog.running) watchdog.start();
        process.write(JSON.stringify({action:action, config:value}) + "\n");
        return true;
    }
    function fail(message) {
        console.error("backend: " + message);
        fault(message);
        healthy = false;
        process.signal(15);
        killTimer.restart();
    }
    function shutdown() {
        shuttingDown = true;
        restartTimer.stop(); watchdog.stop();
        if (process.running) { process.signal(15); killTimer.restart(); }
    }
    Component.onCompleted: { if (autoStart) process.running = true; }
    Component.onDestruction: { shuttingDown = true; }
    property var worker: process
    property var restartClock: restartTimer
    property BackendProcess workerObject: BackendProcess {
        id: process
        Component.onCompleted: { if (session.command.length) command = session.command; }
        onStarted: {
            console.info("backend started pid=" + processId + " recovery=" + session.restartCount);
            session.healthy = false;
            session.pending = 0; session.pendingLoad = false;
            session.started();
            session.send("load", null);
        }
        onExited: (code, status) => {
            killTimer.stop(); watchdog.stop();
            session.healthy = false;
            session.pending = 0; session.pendingLoad = false;
            console.warn("backend exited code=" + code + " status=" + status + " shutdown=" + session.shuttingDown);
            session.finished(code, status);
            if (session.shuttingDown) return;
            if (session.restartCount < session.maxRestarts) {
                session.restartCount++;
                session.fault("Backend завершився (код " + code + "). Відновлення " + session.restartCount + "/" + session.maxRestarts + ".");
                restartTimer.interval = session.restartBaseDelay * Math.pow(2, session.restartCount - 1);
                console.warn("backend recovery " + session.restartCount + "/" + session.maxRestarts + " in " + restartTimer.interval + "ms");
                restartTimer.start();
            } else {
                const message = "Backend припинено після " + session.maxRestarts + " відновлень. Перегляньте logs і виконайте restart.";
                console.error(message); session.fault(message);
            }
        }
        stderr: SplitParser { onRead: data => console.warn("sidebar backend: " + data) }
        stdout: SplitParser {
            onRead: data => {
                try {
                    const result = JSON.parse(data);
                    session.pending = Math.max(0, session.pending - 1);
                    if (result.action === "load" || result.error) session.pendingLoad = false;
                    if (session.pending) watchdog.restart(); else watchdog.stop();
                    session.healthy = !!result.config || session.healthy;
                    if (result.error) console.warn("backend request failed: " + result.error);
                    session.response(result);
                } catch (error) { session.fail("Некоректна відповідь backend: " + error); }
            }
        }
    }
    property Timer recoveryTimerObject: Timer { id: restartTimer; onTriggered: { if (!session.shuttingDown) process.running = true; } }
    property Timer watchdogObject: Timer { id: watchdog; interval: session.responseTimeout; onTriggered: session.fail("Backend не відповідає протягом " + interval + "ms") }
    property Timer killTimerObject: Timer { id: killTimer; interval: 2000; onTriggered: { if (process.running) process.signal(9); } }
}
