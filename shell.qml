import Quickshell
import Quickshell.Io
import QtQuick
import qs.config
import qs.modules.bar

ShellRoot {
    Bar {}

    // qs ipc -c vicshell call theme <function>
    IpcHandler {
        target: "theme"

        function cycleFont(): string {
            Theme.cycleFont()
            return Theme.activeFont
        }
        function getFont(): string {
            return Theme.activeFont
        }
    }
}
