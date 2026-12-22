import Quickshell
import qs.modules.greeter

// Entry point of the login screen, which greetd runs as its greeter:
//   qs -p <vicshell>/greeter.qml
// scripts/install-greeter sets that up. Run it in a normal session to
// preview it.
ShellRoot {
    Greeter {}
}
