import QtQuick
import Quickshell
import Quickshell.Io

// GPG's passphrase prompts, shown in an AuthDialog. GPG asks through
// scripts/pinentry (gpg-agent's pinentry-program), which passes each
// question here and polls for the answer:
//
//   qs ipc -p /usr/local/share/vicshell call pinentry ask '<json request>'
//   qs ipc -p /usr/local/share/vicshell call pinentry result <id>   "" while pending, then
//                                                  "P<passphrase>", "Y"
//                                                  (confirmed) or "C"
//   qs ipc -p /usr/local/share/vicshell call pinentry close <id>    the script gave up
//
// The script makes up each request's random id; an answer is handed out
// once, then forgotten.
Scope {
    id: root

    // { id, mode: password | confirm | message, title, description, prompt,
    //   error, ok, cancel, repeat, repeatError }
    property var request: null
    // Answers not yet collected: id -> answer.
    property var answers: ({})

    function answer(value) {
        if (!request) return
        answers[request.id] = value
        request = null
    }

    IpcHandler {
        target: "pinentry"

        function ask(json: string): void {
            // gpg-agent asks one question at a time: a new one replaces any
            // stale one.
            root.answer("C")
            root.request = JSON.parse(json)
        }
        function result(id: string): string {
            const value = root.answers[id]
            if (value === undefined) return ""
            delete root.answers[id]
            return value
        }
        function close(id: string): void {
            if (root.request?.id === id) root.request = null
        }
    }

    LazyLoader {
        active: root.request !== null

        AuthDialog {
            readonly property var request: root.request ?? ({})

            mode: request.mode ?? "password"
            title: request.title || "Passphrase required"
            message: request.description ?? ""
            prompt: (request.prompt ?? "").replace(/:\s*$/, "") || "Passphrase"
            repeat: request.repeat ?? false
            repeatError: request.repeatError || "Passphrases don't match"
            error: request.error ?? ""
            okText: request.ok || (mode === "password" ? "Unlock" : "OK")
            cancelText: request.cancel || "Cancel"

            onSubmitted: response => root.answer(mode === "password" ? "P" + response : "Y")
            onCancelled: root.answer("C")
        }
    }
}
