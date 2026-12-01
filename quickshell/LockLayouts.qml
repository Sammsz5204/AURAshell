pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "LockLayout.js" as Layouts

Scope {
    id: store
    property var entries: []
    property string selected: ""
    property var pending: null
    signal saved(bool success)
    readonly property var layout: {
        const entry = entries.find(e => e.name === selected);
        if (entry)
            return entry.layout;
        const fallback = Layouts.preset(0);
        if (Appearance.data.clockStyle !== undefined) {
            fallback.modules[0].style = [2, 0, 1][Appearance.clockStyle];
            fallback.modules[0].scale = [.8, 1, 1.2][Appearance.clockSize];
        }
        return fallback;
    }
    function commit(rows, name) {
        if (pending || !rows.length || !rows.some(r => r.name === name))
            return false;
        pending = {
            version: 1,
            active: name,
            layouts: rows.map(r => ({
                        name: r.name,
                        layout: Layouts.clean(r.layout)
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
                    layout: Layouts.clean(r.layout)
                }));
        selected = entries.some(r => r.name === v.active) ? v.active : entries[0]?.name || "";
    }
    FileView {
        id: file
        path: Quickshell.stateDir + "/lock-layouts.json"
        printErrors: false
        watchChanges: true
        blockLoading: true
        onFileChanged: reload()
        onLoaded: {
            try {
                store.read(JSON.parse(text()));
            } catch (e) {
                console.warn("Lock layout", e.message);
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
            console.warn("Lock layout", FileViewError.toString(error));
        }
    }
}
