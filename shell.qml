import Quickshell
import Quickshell.Io
import QtQuick
import qs.config
import qs.modules.background
import qs.modules.bar

ShellRoot {
    Background {}
    Bar {}

    // qs ipc -c vicshell call theme <function>
    IpcHandler {
        target: "theme"

        function cycleFont(): string {
            Theme.cycleFont()
            return Theme.activeFont
        }
        function prevFont(): string {
            Theme.cycleFont(-1)
            return Theme.activeFont
        }
        function getFont(): string {
            return Theme.activeFont
        }
        function cyclePalette(): string {
            Theme.cyclePalette()
            return Theme.activePalette.name
        }
        function prevPalette(): string {
            Theme.cyclePalette(-1)
            return Theme.activePalette.name
        }
        function getPalette(): string {
            return Theme.activePalette.name
        }
    }
}
