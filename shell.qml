import Quickshell
import Quickshell.Io
import QtQuick
import qs.config
import qs.modules.background
import qs.modules.capture
import qs.modules.bar
import qs.modules.config
import qs.modules.integration
import qs.modules.launcher
import qs.modules.notifications
import qs.modules.auth
import qs.modules.lock
import qs.modules.power

ShellRoot {
    Background {}
    Bar {
        onOpenSettings: configWindow.toggle()
        onOpenLauncher: launcher.open = true
    }
    ConfigWindow {
        id: configWindow
    }
    PaletteEditor {}
    NewPalette {}
    Toasts {}
    KdeColors {}
    HyprRounding {}
    GreeterSync {}
    Idle {}
    Launcher {
        id: launcher
    }
    WidgetLauncher {}
    CaptureOverlay {}
    PolkitPrompt {}
    Pinentry {}
    Lock {}
    PowerOverlay {}

    // qs ipc -p /usr/local/share/vicshell call theme <function>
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
        function cycleGenre(): string {
            Theme.cycleGenre()
            return Theme.activePalette.genre ?? ""
        }
        function prevGenre(): string {
            Theme.cycleGenre(-1)
            return Theme.activePalette.genre ?? ""
        }
        function getPalette(): string {
            return Theme.activePalette.name
        }
    }
}
