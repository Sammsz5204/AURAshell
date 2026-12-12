pragma Singleton
import QtQuick
import "LauncherRegistry.js" as Registry

QtObject {
    id: config
    property int settingsPage: 0
    readonly property var prefs: DesktopPrefs.values.launcher
    readonly property var defaults: Registry.defaults
    // DesktopPrefs replaces the containing map. Primitive boundaries keep
    // changes to other groups and purely visual edits out of the search index.
    readonly property string optionsText: prefs.options
    readonly property string bookmarksText: prefs.bookmarks
    readonly property string usageText: prefs.usage
    readonly property var options: Object.assign({}, defaults, Registry.read(optionsText, {}))
    readonly property var bookmarks: Registry.read(bookmarksText, [])
    readonly property var usage: Registry.read(usageText, [])
    readonly property var sections: Registry.order(defaults.home, options.home)
    readonly property string providerKey: JSON.stringify([options.order, options.overrides])
    readonly property var providers: {
        const [order, overrides] = JSON.parse(providerKey)
        return Registry.order(defaults.order, order).map(id => Object.assign({}, Registry.find(id), overrides[id] || {}))
    }
    // Bound by the installed desktop entries and invalidated with their metadata.
    readonly property var appIndex: AppCatalog.apps.map(app => {
        const entry = app.entry
        const actions = (entry.actions || []).map(action => action.name)
        return {entry, title:Registry.fold(entry.name), actions,
                terms:Registry.fold([app.terms,entry.categories.join(" "),actions.join(" ")].join(" "))}
    })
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
