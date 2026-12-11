pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "TypeStyle.js" as Styles

Scope {
    id: store
    property var scopes: ({})
    property var pending: null
    signal finished(bool success)
    function inherited(key, role) {
        if (key === "global") return {}
        if (key.startsWith("role.")) return scopes.global || {}
        return Styles.combine(scopes.global, scopes["role."+(role || Styles.roleFor(key))])
    }
    function effective(key, local, role) {
        return Styles.combine(inherited(key, role), scopes[key], local)
    }
    function save(key, style) {
        if (pending || !Styles.components.some(row => row[0] === key)) return
        const clean=Styles.clean(style)
        if (JSON.stringify(clean)===JSON.stringify(scopes[key] || {})) {
            finished(true)
            return
        }
        pending = Object.assign({}, scopes, { [key]: clean })
        file.setText(JSON.stringify({version:1, scopes:pending}))
    }
    FileView {
        id: file
        path: Quickshell.stateDir + "/typography.json"
        blockLoading: true
        printErrors: false
        onLoaded: {
            try {
                const input = JSON.parse(text())
                if (input.version !== 1 || !input.scopes) return
                const next = {}
                for (const row of Styles.components) next[row[0]] = Styles.clean(input.scopes[row[0]])
                store.scopes = next
            } catch (e) { console.warn("Typography", e.message) }
        }
        onSaved: {
            store.scopes = store.pending
            store.pending = null
            store.finished(true)
        }
        onSaveFailed: { store.pending = null; store.finished(false) }
    }
}
