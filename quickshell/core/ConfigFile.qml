import QtQuick
import Quickshell.Io

// FileView can cache bytes before the write succeeds, and skips identical
// setText calls without emitting saved. Separate reads from one-shot writers.
FileView {
    id: config
    blockLoading: true
    printErrors: false
    property string persisted: ""
    signal committed()
    signal failed(string reason)
    onLoaded: persisted = text()
    function commit(document) {
        const bytes = JSON.stringify(document)
        if (bytes === persisted) {
            committed()
            return
        }
        const task = writer.createObject(config,{path: config.path, bytes: bytes})
        if (task) task.setText(bytes)
        else failed("Não foi possível iniciar a gravação")
    }
    readonly property Component writer: Component {
        FileView {
            required property string bytes
            preload: false
            atomicWrites: true
            printErrors: false
            onSaved: {
                config.persisted = bytes
                config.committed()
                destroy()
            }
            onSaveFailed: error => {
                config.failed(FileViewError.toString(error))
                destroy()
            }
        }
    }
}
