import qs.core
import QtQuick
import Quickshell


// Release the shared route subscription on panel close.
Scope {
    id: root
    required property bool watching
    NetworkLease { active: root.watching }
    readonly property string gateway: NetworkRoute.gateway
    readonly property string device: NetworkRoute.device
    readonly property bool routeKnown: NetworkRoute.routeKnown
    readonly property var notices: ({dnd:Notices.prefs.dnd,count:Notices.unread})
    readonly property int minutes: Metrics.sample.uptime ?? 0
    readonly property string uptime: minutes < 60 ? minutes + " min" : Math.floor(minutes / 60) + " h " + (minutes % 60) + " min"
    function toggleDnd() { DesktopPrefs.set("notices","dnd",!Notices.prefs.dnd) }
}
