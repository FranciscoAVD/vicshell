pragma Singleton

import QtQuick
import Quickshell

// Default apps set by MIME type in ~/.config/mimeapps.list. The terminal
// and browser have their own mechanisms: see Terminal and Browser.
Singleton {
    // Opens folders; also Hyprland's file manager bind (through gtk-launch).
    readonly property MimeDefault fileManager: MimeDefault {
        mimeType: "inode/directory"
        category: "FileManager"
    }
    // Opens plain text files, and the text types that derive from it
    // (source code, config files) unless they have their own default.
    readonly property MimeDefault textEditor: MimeDefault {
        mimeType: "text/plain"
        category: "TextEditor"
    }
}
