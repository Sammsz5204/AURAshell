pragma Singleton
import QtQuick
import "LauncherRegistry.js" as Registry

QtObject {
    id: config
    property int settingsPage: 0
    readonly property var prefs: DesktopPrefs.values.launcher
    readonly property var defaults: Registry.defaults
    readonly property var options: Object.assign({}, defaults, Registry.read(prefs.options, {}))
    readonly property var bookmarks: Registry.read(prefs.bookmarks, [])
    readonly property var usage: Registry.read(prefs.usage, [])
    readonly property var sections: Registry.order(defaults.home, options.home)
    readonly property var providers: Registry.order(defaults.order, options.order).map(id => Object.assign({}, Registry.find(id), options.overrides[id] || {}))
    function get(id) {
        return providers.find(p => p.id === id);
    }
    function save(key, value) {
        DesktopPrefs.set("launcher", key, JSON.stringify(value));
    }
    function set(key, value) {
        save("options", Object.assign({}, options, {
            [key]: value
        }));
        if (key === "history")
            save("usage", usage.slice(0, value));
    }
    function change(id, key, value) {
        const item = Object.assign({}, options.overrides[id]);
        if (value === undefined)
            delete item[key];
        else
            item[key] = value;
        set("overrides", Object.assign({}, options.overrides, {
            [id]: item
        }));
    }
    function prefixOK(id, value) {
        return /^[a-z][a-z0-9_-]{0,11}$/.test(value) && !providers.some(p => p.id !== id && p.prefix === value);
    }
    function move(key, index, delta) {
        const items = (key === "order" ? providers.map(p => p.id) : key === "home" ? sections : bookmarks).slice();
        if (index + delta < 0 || index + delta >= items.length)
            return;
        items.splice(index + delta, 0, items.splice(index, 1)[0]);
        if (key === "bookmarks")
            save(key, items);
        else
            set(key, items);
    }
    function pin(id) {
        const list = prefs.favorites;
        DesktopPrefs.set("launcher", "favorites", list.includes(id) ? list.filter(x => x !== id) : [...list, id]);
    }
    function remember(row) {
        if (!options.history || !["apps", "commands", "time", "settings"].includes(row.provider) || row.seconds)
            return;
        const count = usage.find(x => x.id === row.id)?.count || 0;
        save("usage", [
            {
                id: row.id,
                count: Math.min(999, count + 1)
            },
            ...usage.filter(x => x.id !== row.id)].slice(0, options.history));
    }
}
