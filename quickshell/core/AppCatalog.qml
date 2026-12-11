pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.SystemTray

Scope {
    id: catalog
    readonly property var apps: DesktopEntries.applications.values.filter(a => !a.noDisplay && a.name).map(a => ({
                entry: a,
                name: a.name.toLocaleLowerCase(),
                terms: [a.genericName, a.comment, ...a.keywords].join(" ").toLocaleLowerCase()
            })).sort((a, b) => a.name.localeCompare(b.name))

    property var themedIcons: ({})
    readonly property var iconNames: {
        const names = new Set();
        for (const app of apps) {
            for (const name of [app.entry.icon, app.entry.id, app.entry.startupClass])
                if (name && (!name.includes("/") || name.startsWith("/")))
                    names.add(name);
        }
        for (const item of SystemTray.items.values) {
            const name = trayThemeName(item.icon);
            if (name && !Quickshell.hasThemeIcon(name)) names.add(name);
        }
        return Array.from(names);
    }
    property var resolving: []
    property bool pending: false
    function resolveIcons() {
        if (lookup.running) {
            pending = true;
            return;
        }
        pending = false;
        resolving = iconNames;
        if (!resolving.length) {
            themedIcons = ({});
            return;
        }
        lookup.command = ["lua5.1", Quickshell.shellPath("theme_icons.lua"), ...resolving];
        lookup.running = true;
    }
    readonly property string iconKey: iconNames.join("\n")
    onIconKeyChanged: Qt.callLater(resolveIcons)
    function trayThemeName(source) {
        const url = String(source);
        return url.startsWith("image://icon/") && !url.includes("?") ? url.slice(13) : "";
    }
    function trayIcon(item) {
        const name = trayThemeName(item.icon);
        if (!name || Quickshell.hasThemeIcon(name)) return item.icon;
        return themedIcons[name] || icon(DesktopEntries.heuristicLookup(item.id));
    }
    Process {
        id: lookup
        stdout: StdioCollector {
            onStreamFinished: {
                const paths = text.split("\n");
                const icons = {};
                catalog.resolving.forEach((name, i) => {
                    if (paths[i])
                        icons[name] = paths[i];
                });
                catalog.themedIcons = icons;
            }
        }
        onExited: if (catalog.pending)
            Qt.callLater(catalog.resolveIcons)
    }

    function search(query) {
        const q = query.trim().toLocaleLowerCase();
        if (!q)
            return apps;
        const prefix = [], names = [], other = [];
        for (const app of apps) {
            if (app.name.startsWith(q))
                prefix.push(app);
            else if (app.name.includes(q))
                names.push(app);
            else if (app.terms.includes(q))
                other.push(app);
        }
        return prefix.concat(names, other);
    }

    function icon(entry, alternateOnly) {
        const name = alternateOnly ? "" : (entry?.icon || "");
        // Validate absolute desktop-entry paths in the existing GTK batch.
        // Broken vendor paths can still resolve by basename in another theme.
        if (name.startsWith("/") && themedIcons[name]) return themedIcons[name];
        const iconName = name.slice(name.lastIndexOf("/") + 1);
        if (name.startsWith("file:"))
            return name;
        for (const candidate of [iconName, iconName.replace(/\.(svg|png|xpm)$/i, ""), entry?.id, entry?.startupClass]) {
            if (candidate && themedIcons[candidate])
                return themedIcons[candidate];
            if (candidate && Quickshell.hasThemeIcon(candidate))
                return Quickshell.iconPath(candidate);
        }
        return "";
    }
}
