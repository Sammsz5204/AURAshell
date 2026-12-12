pragma Singleton
import QtQuick
import QtQml.Models
import Quickshell
import Quickshell.Io
import Quickshell.Services.Notifications

Scope {
    id: hub
    property bool locked: false
    property var controlsScreen: null
    onControlsScreenChanged: if (controlsScreen) banners=[]
    property var centerScreen: null
    readonly property bool centerOpen: centerScreen !== null
    property var records: []
    property var banners: []
    property var live: ({})
    property int serial: 0
    readonly property var prefs: DesktopPrefs.values.notices
    readonly property int limit: Math.min(500, Math.max(0, prefs.history))
    readonly property int unread: records.reduce((sum, r) => sum + (r.unread ? 1 : 0), 0)
    readonly property var apps: Array.from(new Set(records.map(r => r.app)))
    readonly property var groups: {
        const result = new Map();
        for (const r of records) {
            if (!result.has(r.app))
                result.set(r.app, []);
            result.get(r.app).push(r);
        }
        return Array.from(result.keys()).map(app => ({
                    app,
                    items: result.get(app)
                }));
    }
    property string hoveredKey: ""
    function archive() {
        write.restart();
    }
    function trim() {
        let i = 0;
        const kept = records.filter(r => live[r.key] || (!r.transient && i++ < limit));
        if (kept.length !== records.length)
            records = kept;
        archive();
    }
    function readAll() {
        if (unread) {
            records = records.map(r => r.unread ? Object.assign({}, r, {
                    unread: false
                }) : r);
            archive();
        }
    }
    function hide(key) {
        banners = banners.filter(k => k !== key);
    }
    function remove(key) {
        hide(key);
        records = records.filter(r => r.key !== key);
        const n = live[key];
        if (n)
            n.dismiss();
        archive();
    }
    function clear(app) {
        const dismissed = records.filter(r => !app || r.app === app);
        if (!dismissed.length)
            return;
        const keys = new Set(dismissed.map(r => r.key));
        const clients = dismissed.map(r => live[r.key]).filter(Boolean);
        const next = Object.assign({}, live);
        for (const key of keys)
            delete next[key];
        live = next;
        records = records.filter(r => !keys.has(r.key));
        banners = banners.filter(key => !keys.has(key));
        for (const n of clients)
            n.dismiss();
        archive();
    }
    function mute(app) {
        const old = prefs.mutedApps;
        DesktopPrefs.set("notices", "mutedApps", old.includes(app) ? old.filter(a => a !== app) : [...old, app].slice(-256));
    }
    function recordingSaved(path) {
        const stamp=Date.now(), key="recording-"+stamp.toString(36)+"-"+(++serial)
        const row={key:key,id:0,stamp:stamp,app:"AURA",title:"Gravação salva",body:path.split("/").pop(),icon:"media-record",desktopEntry:"",urgency:1,unread:!centerOpen,transient:false,recordingFile:path}
        records=[row,...records]
        if(Gaming.permits("AURA",false) && !locked && !centerOpen && !controlsScreen && !prefs.dnd && !prefs.mutedApps.includes("AURA"))banners=[key,...banners]
        if(!banners.includes(key))trim();else archive()
    }
    function snapshot(n, key, stamp, unread) {
        return {
            key,
            id: n.id,
            stamp,
            app: (n.appName || n.desktopEntry || "Aplicativo").slice(0, 160),
            desktopEntry: n.desktopEntry,
            title: n.summary.slice(0, 512),
            body: n.body.slice(0, 4096),
            icon: (n.appIcon || "").slice(0, 512),
            urgency: n.urgency,
            unread,
            transient: n.transient
        };
    }
    function replace(n, key) {
        const prev = records.find(r => r.key === key);
        if (!prev || !live[key])
            return;
        if (locked && !prefs.deferPrivate) {
            Qt.callLater(() => {
                if (live[key])
                    remove(key);
            });
            return;
        }
        records = records.map(r => r === prev ? snapshot(n, key, prev.stamp, prev.unread) : r);
        archive();
    }
    function closeRecord(key, reason) {
        if (!live[key])
            return;
        hide(key);
        const next = Object.assign({}, live);
        delete next[key];
        live = next;
        if (reason !== NotificationCloseReason.Expired)
            records = records.filter(r => r.key !== key);
        trim();
    }
    function receive(n) {
        if (locked && !prefs.deferPrivate)
            return;
        n.tracked = true;
        const prev = n.lastGeneration ? records.find(r => r.id === n.id && r.app === n.appName) : null;
        const key = prev?.key || Date.now().toString(36) + "-" + (++serial);
        const rec = snapshot(n, key, prev?.stamp || Date.now(), prev ? prev.unread : !centerOpen);
        live = Object.assign({}, live, {
            [key]: n
        });
        records = [rec, ...records.filter(r => r.key !== key)];
        if (Gaming.permits(rec.app,rec.urgency===NotificationUrgency.Critical) && !locked && !centerOpen && !controlsScreen && !prefs.dnd && !prefs.mutedApps.includes(rec.app) && !n.lastGeneration) {
            banners = [key, ...banners];
            if (prefs.sounds && !n.hints["suppress-sound"])
                Quickshell.execDetached(["paplay", "/usr/share/sounds/freedesktop/stereo/message.oga"]);
        }
        trim();
        // Bound the live set as well as the on-disk archive for persistent clients.
        if (Object.keys(live).length > 500)
            live[records.slice().reverse().find(r => live[r.key]).key].expire();
    }
    onLockedChanged: if (locked) {
        banners = [];
        centerScreen = null;
    }
    onCenterOpenChanged: if (centerOpen) {
        banners = [];
        readAll();
    }
    Connections {
        target: Gaming
        function onQuietChanged() {
            if (Gaming.quiet) hub.banners=hub.banners.filter(key=>{
                const r=hub.records.find(row=>row.key===key)
                return r && Gaming.permits(r.app,r.urgency===NotificationUrgency.Critical)
            })
        }
    }
    onPrefsChanged: {
        if (prefs.dnd)
            banners = [];
        else
            banners = banners.filter(k => !prefs.mutedApps.includes(records.find(r => r.key === k)?.app));
    }
    onLimitChanged: Qt.callLater(trim)
    FileView {
        id: history
        path: Quickshell.stateDir + "/notifications.json"
        printErrors: false
        blockLoading: true
        onLoaded: {
            try {
                const doc = JSON.parse(text());
                if (doc.version === 1 && Array.isArray(doc.rows))
                    hub.records = doc.rows.filter(r => r && typeof r.key === "string" && typeof r.title === "string" && typeof r.app === "string" && !hub.live[r.key]).slice(0, hub.limit).concat(hub.records.filter(r => hub.live[r.key]));
            } catch (e) {
                console.warn("Notification history", e.message);
            }
        }
        onSaveFailed: error => console.warn("Notification history", FileViewError.toString(error))
    }
    Timer {
        id: write
        interval: 80
        onTriggered: history.setText(JSON.stringify({
            version: 1,
            rows: hub.records.filter(r => !r.transient).slice(0, hub.limit)
        }))
    }
    NotificationServer {
        id: server
        actionsSupported: true
        imageSupported: true
        persistenceSupported: true
        keepOnReload: true
        onNotification: n => hub.receive(n)
    }
    PersistentProperties {
        id: startup
        reloadableId: "aura-notification-owner"
        property bool checked: false
    }
    Process {
        // Run once after registration, including when SwayNC won the login race.
        Component.onCompleted: if (!startup.checked) {
            startup.checked = true;
            running = true;
        }
        command: ["python3", "-B", Quickshell.shellPath("notification_handover.py")]
        stdout: StdioCollector {
            onStreamFinished: if (text.trim() === "true" && !DesktopPrefs.saved)
                DesktopPrefs.set("notices", "dnd", true)
        }
    }
    Instantiator {
        model: server.trackedNotifications
        delegate: QtObject {
            id: watcher
            required property var modelData
            readonly property string key: Object.keys(hub.live).find(k => hub.live[k] === modelData) || ""
            // Capture the key before the server removes its object.
            property string trackedKey: ""
            onKeyChanged: if (key)
                trackedKey = key
            readonly property bool paused: !!trackedKey && hub.hoveredKey === trackedKey
            readonly property int timeout: modelData.expireTimeout < 0 ? (modelData.urgency === NotificationUrgency.Critical ? 0 : Math.max(1, hub.prefs.seconds) * 1000) : modelData.expireTimeout
            property real deadline: 0
            property int remaining: 0
            function arm() {
                timer.stop();
                remaining = timeout;
                if (remaining > 0 && !paused) {
                    deadline = Date.now() + remaining;
                    timer.interval = remaining;
                    timer.start();
                }
            }
            onTimeoutChanged: Qt.callLater(arm)
            Component.onCompleted: {
                trackedKey = key;
                arm();
            }
            onPausedChanged: {
                if (paused && timer.running) {
                    remaining = Math.max(1, deadline - Date.now());
                    timer.stop();
                } else if (!paused && remaining > 0) {
                    deadline = Date.now() + remaining;
                    timer.interval = remaining;
                    timer.restart();
                }
            }
            property Timer timer: Timer {
                onTriggered: watcher.modelData.expire()
            }
            property Connections changes: Connections {
                target: watcher.modelData
                function update() {
                    hub.replace(watcher.modelData, watcher.trackedKey);
                    watcher.arm();
                }
                function onSummaryChanged() {
                    update();
                }
                function onBodyChanged() {
                    update();
                }
                function onAppIconChanged() {
                    update();
                }
                function onAppNameChanged() {
                    update();
                }
                function onUrgencyChanged() {
                    update();
                }
                function onTransientChanged() {
                    update();
                }
                function onDesktopEntryChanged() {
                    update();
                }
                function onClosed(reason) {
                    hub.closeRecord(watcher.trackedKey, reason);
                }
            }
        }
    }
}
