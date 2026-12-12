pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Scope {
    id: state
    property bool requestedVisible: false
    property bool started: false
    property bool loadFailed: false
    property var catalog: []
    property var recent: []
    property string copied: ""
    function open() {
        if (Notices.locked) return
        const output=Composition.route("emoji",Composition.focused)
        if (Composition.profile(output).popups.emoji.style==="off") return
        Composition.navigate(output,"emoji")
        Composition.dismissOn(output,"emoji")
        started = true;
        copied = "";
        requestedVisible = true;
    }
    function close() {
        done.stop();
        requestedVisible = false;
    }
    function toggle() {
        if (requestedVisible)
            close();
        else
            open();
    }
    function fold(s) {
        return s.normalize("NFD").replace(/[\u0300-\u036f]/g, "").toLowerCase().replace(/[_:]+/g, " ").trim();
    }
    function copy(entry) {
        if (!entry || !entry.e)
            return;
        Quickshell.clipboardText = entry.e;
        recent = [entry.e, ...recent.filter(value => value !== entry.e)].slice(0, 24);
        history.setText(JSON.stringify(recent));
        copied = entry.e;
        done.restart();
    }
    Timer {
        id: done
        interval: 550
        onTriggered: state.close()
    }
    FileView {
        path: state.started ? Quickshell.shellPath("data/emoji_data.json") : ""
        onLoadFailed: if (state.started) state.loadFailed = true
        onLoaded: {
            try {
                const rows = JSON.parse(text());
                state.loadFailed = false
                state.catalog = rows.map(row => ({
                            e: row.e,
                            n: row.n,
                            search: state.fold(row.k)
                        }));
            } catch (err) {
                state.loadFailed = true
                console.warn("Emoji catalog", err.message);
            }
        }
    }
    FileView {
        id: history
        path: Quickshell.stateDir + "/emoji-recent.json"
        blockLoading: true
        printErrors: false
        onLoaded: {
            try {
                const rows = JSON.parse(text());
                if (Array.isArray(rows))
                    state.recent = rows.filter(v => typeof v === "string").slice(0, 24);
            } catch (err) {
                console.warn("Emoji history", err.message);
            }
        }
        onSaveFailed: error => console.warn("Emoji history", FileViewError.toString(error))
    }
}
