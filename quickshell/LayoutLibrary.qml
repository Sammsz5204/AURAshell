import QtQuick
import Quickshell
import Quickshell.Io


Scope {
    id: store
    required property string filename
    required property var normalize
    required property var fallbackLayout
    property var entries: []
    property string selected: ""
    property var pending: null
    signal saved(bool success)
    readonly property var layout: {
        const entry = entries.find(e => e.name === selected);
        if (entry)
            return entry.layout;
        return fallbackLayout();
    }
    function commit(rows, name) {
        if (pending || !rows.length || !rows.some(r => r.name === name))
            return false;
        pending = {
            version: 1,
            active: name,
            layouts: rows.map(r => ({
                        name: r.name,
                        layout: store.normalize(r.layout)
                    }))
        };
        file.setText(JSON.stringify(pending));
        return true;
    }
    function read(v) {
        if (v.version !== 1 || !Array.isArray(v.layouts))
            return;
        entries = v.layouts.slice(0, 16).filter(r => r && typeof r.name === "string" && r.name.length > 0 && r.name.length <= 40).map(r => ({
                    name: r.name,
                    layout: store.normalize(r.layout)
                }));
        selected = entries.some(r => r.name === v.active) ? v.active : entries[0]?.name || "";
    }
    FileView {
        id: file
        path: Quickshell.stateDir + "/" + store.filename
        printErrors: false
        watchChanges: true
        blockLoading: true
        onFileChanged: reload()
        onLoaded: {
            try {
                store.read(JSON.parse(text()));
            } catch (e) {
                console.warn(store.filename, e.message);
            }
        }
        onSaved: {
            if (store.pending) {
                store.read(store.pending);
                store.pending = null;
                store.saved(true);
            }
        }
        onSaveFailed: error => {
            store.pending = null;
            store.saved(false);
            console.warn(store.filename, FileViewError.toString(error));
        }
    }
}
