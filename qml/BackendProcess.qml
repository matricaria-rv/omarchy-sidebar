import Quickshell
import Quickshell.Io

// shellPath is an on-disk path; QML URLs can be rewritten to qrc:/qs-blackhole.
Process {
    command: ["python3", Quickshell.shellPath("../scripts/backend.py")]
    stdinEnabled: true
}
