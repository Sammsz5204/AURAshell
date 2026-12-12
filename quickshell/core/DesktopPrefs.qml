pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "ShapeStyle.js" as Shapes

Scope {
    id: prefs
    readonly property var defaults: ({
            utilities: {
                autoCopy:true, autoSave:false, directory:"", filename:"%Y-%m-%d_%H-%M-%S", previewSeconds:7, previewPosition:2,
                delay:3, cursor:false, sound:false, history:false, retention:40, exclusions:"", recentColors:[], favoriteColors:[],
                recordPreset:0, videoHeight:720, fps:30, bitrate:3500, videoDirectory:"", systemAudio:true, microphone:false,
                timers:"[]", stopwatch:"{}", fileSearch:false
            },
            startup: {
                enabled: true, session: true, restart: true, reload: false,
                indicatorSize: 120, sequence: ["Cookie9Sided","Cookie6Sided","Pentagon","Pill"],
                turnMs: 900, morphMs: 580, curve: 0, backgroundRole: 0, indicatorRole: 0,
                backgroundHex: "#14161a", indicatorHex: "#b9dcca", branding: false,
                reveal: true, barsEnter: true, widgetsEnter: true, skipReduced: false
            },
            gaming: {config:"{}",profiles:"[]",favorites:[],recent:[],registered:[]},
            monitor: {config:"{}", layouts:"[]", selected:"Hardware"},
            launcher: {
                options: "{}", usage: "[]", bookmarks: "[]", favorites: []
            },
            components: {
                wallStyle:0, shape: 0,
                density: 0, scheme: 0
            },
            files: {
                start:"@home", restore:true, session:"", favorites:[], showHidden:false, thumbnails:true, single:false,
                defaultView:0, iconSize:80, density:1, rail:false, sidebarWidth:190, barButton:true, storage:true,
                panelW:1100,panelH:730,panelX:-1,panelY:-1,minW:520,minH:410,maxW:1900,maxH:1200,
                transparency:0,dynamic:true,animation:100,details:false,confirmTrash:false,owners:false,
                sections:["suggested","recent","modified","favorites","common","devices"],collapsed:[],disabled:[],
                sizeCol:90,typeCol:94,dateCol:146,dbus:false,autoPreview:true,perFolder:false,views:"{}"
            },
            music: {
                folders: [], dynamic: true, artShape: 0, animation: 100, spectrum: true,
                onlineLyrics: false, notifications: false, history: true, openPlayer: true,
                economy: false, compactArt: true, grid: true, appearance: 0
            },
            media: {artwork:true, tint:false},
            motion: {
                reduce: false,
                speed: 100,
                intensity: 100, response:100, overshoot:65, panels:true, selections:true, widgets:true, notifications:true, wallpaper:true
            },
            audio: {
                bars: 12,
                sensitivity: 100,
                attack: 24,
                decay: 105,
                spacing: 4, thickness: 100, rounding: 100,
                mirror: false,
                style: 0,
                smooth: true
            },
            notices: {
                dnd: false,
                position: 0,
                seconds: 6,
                maximum: 3,
                history: 80,
                sounds: false,
                deferPrivate: true,
                animation: 100,
                mutedApps: []
            }
        })
    readonly property bool saved: file.loaded || !!file.persisted
    property var values: defaults
    readonly property var limits: ({
            indicatorSize:[48,260], turnMs:[450,3000], morphMs:[220,1600], curve:[0,2],
            backgroundRole:[0,2], indicatorRole:[0,3],
            defaultView:[0,2], iconSize:[44,156], sidebarWidth:[154,285],panelW:[360,7680],panelH:[310,4320],
            panelX:[-1,7680],panelY:[-1,4320],minW:[440,900],minH:[370,680],maxW:[900,7680],maxH:[680,4320],
            transparency:[0,45],sizeCol:[65,190],typeCol:[65,210],dateCol:[105,240],
            artShape:[0,3], appearance:[0,2], recordPreset:[0,3],videoHeight:[144,2160],fps:[10,60],bitrate:[500,24000],previewSeconds:[1,60],previewPosition:[0,3],delay:[1,60],retention:[5,200],wallStyle:[0,2],response:[60,160],overshoot:[0,100],shape: [0, 2], scheme:[0,2], thickness:[25,100], rounding:[0,100],
            density: [0, 2],
            speed: [50, 150],
            intensity: [0, 100],
            bars: [6, 32],
            sensitivity: [40, 180],
            attack: [8, 100],
            decay: [32, 320],
            spacing: [0, 8],
            style: [0, 4],
            position: [0, 3],
            seconds: [1, 20],
            maximum: [1, 4],
            history: [0, 500],
            animation: [0, 100]
        })
    function clean(key, value, base) {
        if (key === "sequence" && Array.isArray(value)) {
            const names = value.filter(v => Shapes.catalog.includes(v) && v !== "Custom").slice(0,8)
            return new Set(names).size >= 2 ? names : base
        }
        if (key === "backgroundHex" || key === "indicatorHex")
            return typeof value === "string" && /^#[a-f0-9]{6}$/i.test(value) ? value : base
        if (Array.isArray(base))
            return Array.isArray(value) ? Array.from(new Set(value.filter(v => typeof v === "string"))).slice(-256) : base;
        if (typeof value !== typeof base)
            return base;
        if (typeof base !== "number")
            return value;
        const range = limits[key];
        return Number.isFinite(value) ? Math.max(range[0], Math.min(range[1], Math.round(value))) : base;
    }
    function set(group, key, value) {
        if (!defaults[group] || !(key in defaults[group]))
            return;
        value = clean(key, value, defaults[group][key]);
        if (values[group][key] === value)
            return;
        values = Object.assign({}, values, {
            [group]: Object.assign({}, values[group], {
                [key]: value
            })
        });
        save();
    }
    // Read the existing small snapshot before deciding whether to map a startup layer.
    function startupSettings() {
        file.text()
        return values.startup
    }
    function applyStartup(draft) {
        const next = {}
        for (const key of Object.keys(defaults.startup))
            next[key] = clean(key, draft[key], defaults.startup[key])
        values = Object.assign({}, values, {startup:next})
        save()
    }
    function reset(group) {
        values = Object.assign({}, values, {
            [group]: Object.assign({}, defaults[group])
        });
        save();
    }
    property string saveError: ""
    // Edits remain live. Serialize writes and coalesce changes arriving while
    // the previous snapshot is in flight. No work is scheduled while idle.
    property var writing: null
    function save() {
        if (writing) return
        writing = values
        saveError = ""
        file.commit({version:1,groups:writing})
    }
    ConfigFile {
        id: file
        path: Quickshell.stateDir + "/desktop-preferences.json"
        onCommitted: {
            const again = prefs.writing !== prefs.values
            prefs.writing = null
            if (again) prefs.save()
        }
        onFailed: reason => {
            prefs.writing = null
            prefs.saveError = "Falha ao salvar · " + reason
        }
        onLoaded: {
            try {
                const doc = JSON.parse(text());
                if (doc.version !== 1)
                    return;
                const all = {};
                for (const group of Object.keys(prefs.defaults)) {
                    all[group] = Object.assign({}, prefs.defaults[group]);
                    for (const key of Object.keys(all[group])) {
                        const v = doc.groups?.[group]?.[key], base = all[group][key];
                        all[group][key] = prefs.clean(key, v, base);
                    }
                }
                prefs.values = all;
            } catch (e) {
                console.warn("AURA preferences", e.message);
            }
        }
    }
}
